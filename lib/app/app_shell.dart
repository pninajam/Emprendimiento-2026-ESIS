part of '../main.dart';

const _sand = BrandColors.desert100;
const _sandLight = BrandColors.desert50;
const _clay = BrandColors.terracotta500;
const _clayDark = BrandColors.terracotta700;
const _ochre = BrandColors.terracotta600;
const _charcoal = BrandColors.desert900;
const _muted = BrandColors.desert800;
const _line = BrandColors.desert200;
const _nearbyRadiusKm = 25.0;
const _tacnaCenter = LatLng(-18.014, -70.253);

class TravelTacApp extends StatelessWidget {
  const TravelTacApp({
    this.catalogRepository,
    this.catalogConfigurationError,
    super.key,
  });

  final CatalogRepository? catalogRepository;
  final String? catalogConfigurationError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TACNA GO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _sandLight,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _clay,
          primary: _clay,
          secondary: BrandColors.andes500,
          tertiary: BrandColors.andes600,
          primaryContainer: BrandColors.terracotta100,
          onPrimaryContainer: BrandColors.terracotta700,
          surface: _sandLight,
          onSurface: _charcoal,
        ),
        fontFamily: 'Trebuchet MS',
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: _charcoal,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
          headlineMedium: TextStyle(
            color: _charcoal,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
          titleLarge: TextStyle(
            color: _charcoal,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          bodyMedium: TextStyle(color: _muted, height: 1.45),
        ),
      ),
      home: TravelTacHome(
        catalogRepository: catalogRepository,
        catalogConfigurationError: catalogConfigurationError,
      ),
    );
  }
}
