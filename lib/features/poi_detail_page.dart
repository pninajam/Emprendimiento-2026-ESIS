part of '../main.dart';

enum _AudioGuideStatus { notDownloaded, downloading, loading, ready, error }

class PoiDetailPage extends StatefulWidget {
  const PoiDetailPage({
    required this.poi,
    required this.isDownloaded,
    required this.onDownload,
    super.key,
  });

  final Poi poi;
  final bool isDownloaded;
  final VoidCallback onDownload;

  @override
  State<PoiDetailPage> createState() => _PoiDetailPageState();
}

class _PoiDetailPageState extends State<PoiDetailPage> {
  late bool _isDownloaded;
  final _audioPlayer = AudioPlayer();
  final _offlineAssetStore = OfflineAssetStore();
  final _audioHttpClient = HttpClient();
  StreamSubscription<PlayerState>? _audioStateSubscription;
  StreamSubscription<Duration>? _audioPositionSubscription;
  StreamSubscription<Duration>? _audioDurationSubscription;
  PlayerState _audioState = PlayerState.stopped;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;
  File? _cachedAudioFile;
  _AudioGuideStatus _audioGuideStatus = _AudioGuideStatus.notDownloaded;
  String? _audioError;
  int _audioBytesDownloaded = 0;
  int? _audioTotalBytes;
  bool _isPreparingAudio = false;

  @override
  void initState() {
    super.initState();
    _isDownloaded = widget.isDownloaded;
    unawaited(_loadCachedAudio());
    _audioStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _audioState = state;
        if (state == PlayerState.playing ||
            state == PlayerState.paused ||
            state == PlayerState.completed) {
          _audioGuideStatus = _AudioGuideStatus.ready;
        }
      });
    });
    _audioPositionSubscription = _audioPlayer.onPositionChanged.listen((
      position,
    ) {
      if (mounted) setState(() => _audioPosition = position);
    });
    _audioDurationSubscription = _audioPlayer.onDurationChanged.listen((
      duration,
    ) {
      if (mounted) setState(() => _audioDuration = duration);
    });
  }

  @override
  void dispose() {
    unawaited(_audioStateSubscription?.cancel());
    unawaited(_audioPositionSubscription?.cancel());
    unawaited(_audioDurationSubscription?.cancel());
    unawaited(_audioPlayer.dispose());
    _audioHttpClient.close(force: true);
    super.dispose();
  }

  Future<void> _loadCachedAudio() async {
    final audioUrl = widget.poi.audioUrl;
    if (audioUrl == null) return;

    try {
      final cachedFile = await _offlineAssetStore.findCachedAsset(
        audioUrl,
        poiId: widget.poi.id,
      );
      if (!mounted || cachedFile == null) return;
      setState(() {
        _cachedAudioFile = cachedFile;
        _audioGuideStatus = _AudioGuideStatus.ready;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _audioGuideStatus = _AudioGuideStatus.error;
        _audioError = 'No se pudo comprobar el audio guardado: $error';
      });
    }
  }

  Future<void> _toggleAudio() async {
    final audioUrl = widget.poi.audioUrl;
    if (audioUrl == null || _isPreparingAudio) return;

    try {
      if (_audioState == PlayerState.playing) {
        await _audioPlayer.pause();
      } else if (_audioState == PlayerState.paused) {
        await _audioPlayer.resume();
      } else {
        setState(() {
          _isPreparingAudio = true;
          _audioError = null;
        });
        var audioFile = _cachedAudioFile;
        if (audioFile == null || !await audioFile.exists()) {
          setState(() {
            _audioGuideStatus = _AudioGuideStatus.downloading;
            _audioBytesDownloaded = 0;
            _audioTotalBytes = null;
          });
          audioFile = await _offlineAssetStore.download(
            audioUrl,
            poiId: widget.poi.id,
            client: _audioHttpClient,
            onProgress: (downloaded, total) {
              if (!mounted) return;
              setState(() {
                _audioBytesDownloaded = downloaded;
                _audioTotalBytes = total;
              });
            },
          );
          _cachedAudioFile = audioFile;
        }
        if (!mounted) return;
        setState(() => _audioGuideStatus = _AudioGuideStatus.loading);
        await _audioPlayer.play(DeviceFileSource(audioFile.path));
      }
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _audioGuideStatus = _AudioGuideStatus.error;
        _audioError = 'No se pudo preparar la audioguía: $error';
      });
    } finally {
      _isPreparingAudio = false;
      if (mounted) setState(() {});
    }
  }

  String get _audioStatusMessage {
    switch (_audioGuideStatus) {
      case _AudioGuideStatus.notDownloaded:
        return 'Se descargará de internet al reproducirla.';
      case _AudioGuideStatus.downloading:
        final totalBytes = _audioTotalBytes;
        if (totalBytes == null || totalBytes <= 0) {
          return 'Descargando de internet… '
              '${_formatAudioBytes(_audioBytesDownloaded)}';
        }
        final percent = (_audioBytesDownloaded * 100 / totalBytes)
            .clamp(0, 100)
            .round();
        return 'Descargando de internet… $percent%';
      case _AudioGuideStatus.loading:
        return 'Descarga completa · cargando audio…';
      case _AudioGuideStatus.ready:
        return 'Audio descargado y guardado en este dispositivo.';
      case _AudioGuideStatus.error:
        return _audioError ?? 'No se pudo preparar el audio.';
    }
  }

  String _formatAudioBytes(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatAudioTime(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final poi = widget.poi;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _sandLight,
        title: const Text('Punto de interés'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
        children: [
          _PoiCoverImage(poi: poi),
          const SizedBox(height: 20),
          Text(poi.category.toUpperCase(), style: _eyebrowStyle),
          const SizedBox(height: 7),
          Text(poi.name, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 11),
          Row(
            children: [
              const Icon(Icons.place_outlined, size: 18, color: _clay),
              const SizedBox(width: 5),
              Expanded(child: Text(poi.location)),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Sobre este lugar',
            style: TextStyle(
              color: _charcoal,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            poi.description,
            style: const TextStyle(color: _muted, fontSize: 15, height: 1.6),
          ),
          if (poi.story != null) ...[
            const SizedBox(height: 20),
            const Text(
              'Historia',
              style: TextStyle(
                color: _charcoal,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              poi.story!,
              style: const TextStyle(color: _muted, fontSize: 15, height: 1.6),
            ),
          ],
          const SizedBox(height: 22),
          _SettingsSection(
            title: 'Audioguía',
            icon: Icons.headphones_rounded,
            children: [
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: poi.audioUrl == null || _isPreparingAudio
                        ? null
                        : _toggleAudio,
                    tooltip: _audioState == PlayerState.playing
                        ? 'Pausar audioguía'
                        : 'Reproducir audioguía',
                    icon: Icon(
                      _audioState == PlayerState.playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          poi.audioUrl == null
                              ? 'No hay audioguía publicada para este punto de interés.'
                              : 'Audioguía principal',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                        if (poi.audioUrl != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (_audioGuideStatus ==
                                      _AudioGuideStatus.downloading ||
                                  _audioGuideStatus ==
                                      _AudioGuideStatus.loading)
                                const SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              else
                                Icon(
                                  _audioGuideStatus == _AudioGuideStatus.ready
                                      ? Icons.offline_pin_outlined
                                      : _audioGuideStatus ==
                                            _AudioGuideStatus.error
                                      ? Icons.error_outline
                                      : Icons.cloud_download_outlined,
                                  size: 15,
                                  color:
                                      _audioGuideStatus ==
                                          _AudioGuideStatus.error
                                      ? BrandColors.red700
                                      : _audioGuideStatus ==
                                            _AudioGuideStatus.ready
                                      ? BrandColors.emerald500
                                      : _muted,
                                ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  _audioStatusMessage,
                                  style: TextStyle(
                                    color:
                                        _audioGuideStatus ==
                                            _AudioGuideStatus.error
                                        ? BrandColors.red700
                                        : _audioGuideStatus ==
                                              _AudioGuideStatus.ready
                                        ? BrandColors.emerald500
                                        : _muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    _formatAudioTime(_audioPosition),
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                  Expanded(
                    child: Slider(
                      value: _audioDuration.inMilliseconds == 0
                          ? 0
                          : _audioPosition.inMilliseconds
                                .clamp(0, _audioDuration.inMilliseconds)
                                .toDouble(),
                      max: _audioDuration.inMilliseconds == 0
                          ? 1
                          : _audioDuration.inMilliseconds.toDouble(),
                      onChanged:
                          poi.audioUrl == null ||
                              _isPreparingAudio ||
                              _audioDuration == Duration.zero
                          ? null
                          : (value) => _audioPlayer.seek(
                              Duration(milliseconds: value.round()),
                            ),
                    ),
                  ),
                  Text(
                    _formatAudioTime(_audioDuration),
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
              if (poi.audioUrl == null)
                const _DemoDataNotice(
                  message:
                      'Comprueba que este punto tenga una fila de tipo '
                      '"audio" en multimedia.',
                ),
            ],
          ),
          if (poi.supplementaryImageUrls.isNotEmpty) ...[
            const SizedBox(height: 14),
            _PoiImageCarousel(
              imageUrls: poi.supplementaryImageUrls,
              localAssetPaths: poi.localAssetPaths,
              color: poi.color,
            ),
          ],
          const SizedBox(height: 14),
          _SettingsSection(
            title: 'Contenido sin conexión',
            icon: Icons.download_rounded,
            children: [
              const Text(
                'La audioguía se guarda al reproducirla. El paquete de la pestaña Offline incluye todos los audios, imágenes y el mapa de Miculla.',
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isDownloaded ? null : widget.onDownload,
                  icon: Icon(
                    _isDownloaded
                        ? Icons.check_circle_outline_rounded
                        : Icons.download_rounded,
                  ),
                  label: Text(
                    _isDownloaded
                        ? 'Incluido en el paquete offline'
                        : 'Descargar paquete offline completo',
                  ),
                ),
              ),
              const _DemoDataNotice(
                message:
                    'Los archivos se conservan en el almacenamiento de la app '
                    'hasta que se eliminen sus datos o se desinstale.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PoiCoverImage extends StatelessWidget {
  const _PoiCoverImage({required this.poi});

  final Poi poi;

  @override
  Widget build(BuildContext context) {
    final imageUrl = poi.coverImageUrl;
    final localPath = imageUrl == null ? null : poi.localAssetPaths[imageUrl];
    return Container(
      height: 210,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: poi.color,
        borderRadius: BorderRadius.circular(24),
      ),
      child: imageUrl == null
          ? _PoiImagePlaceholder(icon: poi.icon)
          : localPath != null
          ? Image.file(
              File(localPath),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _PoiImagePlaceholder(icon: poi.icon),
            )
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _PoiImagePlaceholder(icon: poi.icon),
            ),
    );
  }
}

class _PoiImageCarousel extends StatelessWidget {
  const _PoiImageCarousel({
    required this.imageUrls,
    required this.localAssetPaths,
    required this.color,
  });

  final List<String> imageUrls;
  final Map<String, String> localAssetPaths;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (imageUrls.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 9),
          child: Text(
            'Imágenes complementarias',
            style: TextStyle(
              color: _charcoal,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imageUrls.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) => ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 220,
                child: _imageFor(imageUrls[index], color),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _imageFor(String imageUrl, Color color) {
    final localPath = localAssetPaths[imageUrl];
    if (localPath != null) {
      return Image.file(
        File(localPath),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _PoiImagePlaceholder(
          icon: Icons.broken_image_outlined,
          backgroundColor: color,
        ),
      );
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _PoiImagePlaceholder(
        icon: Icons.broken_image_outlined,
        backgroundColor: color,
      ),
    );
  }
}

class _PoiImagePlaceholder extends StatelessWidget {
  const _PoiImagePlaceholder({required this.icon, this.backgroundColor});

  final IconData icon;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor ?? Colors.transparent,
      child: Center(
        child: Icon(icon, size: 68, color: Colors.white.withValues(alpha: 0.9)),
      ),
    );
  }
}
