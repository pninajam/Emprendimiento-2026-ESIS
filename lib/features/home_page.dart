part of '../main.dart';

const _splashDuration = Duration(milliseconds: 1500);

class TravelTacHome extends StatefulWidget {
  const TravelTacHome({
    this.catalogRepository,
    this.catalogConfigurationError,
    super.key,
  });

  final CatalogRepository? catalogRepository;
  final String? catalogConfigurationError;

  @override
  State<TravelTacHome> createState() => _TravelTacHomeState();
}

class _TravelTacHomeState extends State<TravelTacHome> {
  int _tabIndex = 0;
  String _query = '';
  String _category = 'Todos';
  final _exploreController = TextEditingController();
  late final OfflinePackageManager _offlinePackageManager;
  Timer? _splashTimer;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _offlinePackageManager = OfflinePackageManager(
      catalogRepository: widget.catalogRepository,
    );
    unawaited(_offlinePackageManager.load());
    _splashTimer = Timer(_splashDuration, () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _exploreController.dispose();
    _offlinePackageManager.dispose();
    super.dispose();
  }

  void _openExplore({String? category}) {
    setState(() {
      _tabIndex = 1;
      if (category != null) _category = category;
    });
  }

  void _openPoi(Poi poi) {
    Poi? offlinePoi;
    for (final item in _offlinePackageManager.offlinePois) {
      if (item.id == poi.id) {
        offlinePoi = item;
        break;
      }
    }
    final poiToOpen = offlinePoi ?? poi;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PoiDetailPage(
          poi: poiToOpen,
          isDownloaded: offlinePoi != null,
          onDownload: _startOfflinePackageDownload,
        ),
      ),
    );
  }

  void _startOfflinePackageDownload() {
    Navigator.of(context).pop();
    setState(() => _tabIndex = 3);
    unawaited(_offlinePackageManager.downloadPackage());
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) return const _TravelTacSplashScreen();

    final pages = [
      HomePage(
        catalogRepository: widget.catalogRepository,
        configurationError: widget.catalogConfigurationError,
        onExplore: () => _openExplore(),
        onMap: () => setState(() => _tabIndex = 2),
        onCategory: (category) => _openExplore(category: category),
        onPoiTap: _openPoi,
      ),
      ExplorePage(
        catalogRepository: widget.catalogRepository,
        configurationError: widget.catalogConfigurationError,
        query: _query,
        category: _category,
        controller: _exploreController,
        onQueryChanged: (query) => setState(() => _query = query),
        onCategoryChanged: (category) => setState(() => _category = category),
        onPoiTap: _openPoi,
      ),
      MapPage(
        catalogRepository: widget.catalogRepository,
        offlinePackageManager: _offlinePackageManager,
        isActive: _tabIndex == 2,
        onPoiTap: _openPoi,
      ),
      DownloadsPage(
        offlinePackageManager: _offlinePackageManager,
        configurationError: widget.catalogConfigurationError,
        onPoiTap: _openPoi,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _tabIndex, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        backgroundColor: _sandLight,
        indicatorColor: _sand,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Explorar',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map_rounded),
            label: 'Mapa',
          ),
          NavigationDestination(
            icon: Icon(Icons.download_outlined),
            selectedIcon: Icon(Icons.download_rounded),
            label: 'Offline',
          ),
        ],
      ),
    );
  }
}

class _TravelTacSplashScreen extends StatelessWidget {
  const _TravelTacSplashScreen();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.96, end: 1),
      duration: _splashDuration,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Scaffold(
        key: const Key('travel-tac-splash'),
        backgroundColor: const Color(0xFF102A43),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 148,
                  height: 148,
                  decoration: BoxDecoration(
                    color: const Color(0xFF20B8B0),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                      width: 7,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Positioned(
                        top: 21,
                        right: 24,
                        child: Icon(
                          Icons.wb_sunny_rounded,
                          color: Color(0xFFF5B942),
                          size: 40,
                        ),
                      ),
                      const Icon(
                        Icons.landscape_rounded,
                        color: Color(0xFF102A43),
                        size: 94,
                      ),
                      const Positioned(
                        bottom: 23,
                        child: Icon(
                          Icons.route_rounded,
                          color: Colors.white,
                          size: 31,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'TACNA GO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'RUTAS · HISTORIAS · AVENTURAS',
                  style: TextStyle(
                    color: Color(0xFF8EE3D8),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  width: 54,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5B942),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    required this.catalogRepository,
    required this.configurationError,
    required this.onExplore,
    required this.onMap,
    required this.onCategory,
    required this.onPoiTap,
    super.key,
  });

  final CatalogRepository? catalogRepository;
  final String? configurationError;
  final VoidCallback onExplore;
  final VoidCallback onMap;
  final ValueChanged<String> onCategory;
  final ValueChanged<Poi> onPoiTap;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PublicCatalog? _catalog;
  String? _catalogError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _catalogError = widget.configurationError;
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    final repository = widget.catalogRepository;
    if (repository == null) {
      setState(() => _isLoading = false);
      return;
    }

    setState(() {
      _isLoading = true;
      _catalogError = null;
    });
    try {
      final catalog = await repository.fetchCatalog();
      if (!mounted) return;
      setState(() => _catalog = catalog);
    } catch (error) {
      if (!mounted) return;
      setState(() => _catalogError = 'No se pudo cargar el inicio: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _catalog;
    final pois = catalog?.pois ?? const <Poi>[];
    final categories = catalog?.categories ?? const <String>[];
    final featured = pois.isEmpty
        ? null
        : pois.firstWhere((poi) => poi.id == '30', orElse: () => pois.first);
    final otherPois = featured == null
        ? const <Poi>[]
        : pois.where((poi) => poi.id != featured.id).take(4);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TU PRÓXIMA AVENTURA', style: _eyebrowStyle),
                        const SizedBox(height: 3),
                        Text(
                          'TACNA GO',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Material(
                    color: _clay,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      key: const Key('home-map-button'),
                      onTap: widget.onMap,
                      borderRadius: BorderRadius.circular(16),
                      child: const SizedBox(
                        width: 50,
                        height: 50,
                        child: Icon(
                          Icons.map_outlined,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Historias, paisajes y cultura te esperan.',
                style: TextStyle(color: _muted, fontSize: 15),
              ),
              const SizedBox(height: 23),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_catalogError != null)
                _CatalogErrorState(
                  message: _catalogError!,
                  onRetry: widget.catalogRepository == null
                      ? null
                      : _loadCatalog,
                )
              else if (featured == null)
                const _EmptyState(
                  icon: Icons.travel_explore_rounded,
                  title: 'Aún no hay puntos para mostrar',
                  message:
                      'Cuando haya atractivos publicados, aparecerán aquí.',
                )
              else ...[
                _SectionHeading(
                  title: 'Un lugar para empezar',
                  action: 'Ver puntos de interés',
                  onAction: widget.onExplore,
                ),
                const SizedBox(height: 13),
                _FeaturedPoiCard(
                  key: ValueKey('home-featured-poi-${featured.id}'),
                  poi: featured,
                  onTap: () => widget.onPoiTap(featured),
                ),
              ],
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 27),
                _SectionHeading(
                  title: 'Explora por interés',
                  action: 'Ver todo',
                  onAction: widget.onExplore,
                ),
                const SizedBox(height: 11),
                SizedBox(
                  height: 43,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 9),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return ActionChip(
                        onPressed: () => widget.onCategory(category),
                        avatar: Icon(
                          _categoryIcon(category),
                          size: 17,
                          color: _clayDark,
                        ),
                        label: Text(category),
                        backgroundColor: _sandLight,
                        side: const BorderSide(color: _line),
                        labelStyle: const TextStyle(
                          color: _charcoal,
                          fontWeight: FontWeight.w600,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      );
                    },
                  ),
                ),
              ],
              if (!_isLoading &&
                  _catalogError == null &&
                  otherPois.isNotEmpty) ...[
                const SizedBox(height: 27),
                _SectionHeading(
                  title: 'También puedes visitar',
                  action: 'Explorar',
                  onAction: widget.onExplore,
                ),
                const SizedBox(height: 11),
                ...otherPois.map(
                  (poi) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PoiListTile(
                      poi: poi,
                      onTap: () => widget.onPoiTap(poi),
                    ),
                  ),
                ),
              ],
              if (!_isLoading && _catalogError == null && featured != null) ...[
                const SizedBox(height: 6),
                const Text(
                  'Catálogo público de TACNA GO.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: _clay,
            padding: const EdgeInsets.symmetric(horizontal: 5),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

class _FeaturedPoiCard extends StatelessWidget {
  const _FeaturedPoiCard({required this.poi, required this.onTap, super.key});

  final Poi poi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final coverImageUrl = poi.coverImageUrl;
    final localCoverPath = coverImageUrl == null
        ? null
        : poi.localAssetPaths[coverImageUrl];

    return Material(
      color: _clayDark,
      borderRadius: BorderRadius.circular(23),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 212,
          child: Stack(
            children: [
              if (localCoverPath != null)
                Positioned.fill(
                  child: Image.file(
                    File(localCoverPath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
                )
              else if (coverImageUrl != null)
                Positioned.fill(
                  child: Image.network(
                    coverImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.expand(),
                  ),
                ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        BrandColors.desert900.withValues(alpha: 0.2),
                        BrandColors.desert900.withValues(alpha: 0.86),
                      ],
                    ),
                  ),
                ),
              ),
              if (coverImageUrl == null) ...[
                Positioned(
                  right: -18,
                  top: -26,
                  child: Icon(
                    Icons.landscape_rounded,
                    size: 190,
                    color: Colors.white.withValues(alpha: 0.09),
                  ),
                ),
                Positioned(
                  right: 25,
                  top: 31,
                  child: Icon(
                    Icons.wb_sunny_rounded,
                    size: 42,
                    color: _sand.withValues(alpha: 0.82),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _sand.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'DESTACADO',
                        style: TextStyle(
                          color: _sandLight,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      poi.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 16,
                          color: _sand,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            poi.location,
                            style: const TextStyle(color: _sand, fontSize: 12),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
