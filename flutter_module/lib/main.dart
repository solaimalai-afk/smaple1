import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'models/weather_models.dart';
import 'screens/city_search_sheet.dart';
import 'screens/details_tab.dart';
import 'screens/live_map_tab.dart';
import 'screens/today_tab.dart';
import 'services/weather_service.dart';
import 'widgets/atmospheric_background.dart';
import 'widgets/weather_glass_card.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const SkyPulseWeatherApp());
}

class SkyPulseWeatherApp extends StatelessWidget {
  const SkyPulseWeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkyPulse Live Weather',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF38BDF8),
        scaffoldBackgroundColor: const Color(0xFF071122),
      ),
      home: const WeatherHomePage(),
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final WeatherService _service = WeatherService();

  WeatherData? _weather;
  bool _loading = true;
  String? _error;
  bool _isCelsius = true;
  int _tabIndex = 0;
  final List<CityLocation> _recentCities = [];

  // Optional animation preview override from the Details tab
  WeatherCondition? _previewCondition;
  bool? _previewIsDay;

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final region = await _service.detectCurrentRegion();
    if (!mounted) return;
    await _loadCity(region);
  }

  Future<void> _loadCity(CityLocation city) async {
    setState(() {
      _loading = _weather == null;
      _error = null;
    });
    try {
      final data = await _service.fetchWeather(city);
      if (!mounted) return;
      setState(() {
        _weather = data;
        _loading = false;
        _recentCities.remove(city);
        _recentCities.insert(0, city);
        if (_recentCities.length > 5) _recentCities.removeLast();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to fetch live weather. Please check your internet connection.';
      });
    }
  }

  Future<void> _openCitySearch() async {
    final active = _weather?.location ?? kPresetCities.first;
    final picked = await showModalBottomSheet<CityLocation>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CitySearchSheet(
        service: _service,
        recentCities: _recentCities,
        activeCity: active,
        onDetectMyRegion: _initAndLoad,
      ),
    );
    if (picked != null && mounted) {
      await _loadCity(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCondition = _previewCondition ??
        _weather?.current.condition ??
        WeatherCondition.partlyCloudy;
    final activeIsDay = _previewIsDay ?? _weather?.current.isDay ?? true;
    final isGoldenHour = _previewCondition == null &&
        (_weather?.isGoldenHour ?? false);
    final windSpeed = _weather?.current.windSpeed ?? 12.0;

    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      body: AtmosphericBackground(
        condition: activeCondition,
        isDay: activeIsDay,
        isGoldenHour: isGoldenHour,
        windSpeed: windSpeed,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildTopBar(),
              if (_previewCondition != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _previewCondition = null;
                      _previewIsDay = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        'Preview: ${_previewCondition!.label} (${activeIsDay ? 'Day' : 'Night'}) • Tap for Live',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(child: _buildBody(activeCondition, activeIsDay)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _weather == null ? null : _buildGlassNavBar(),
    );
  }

  Widget _buildTopBar() {
    final location = _weather?.location;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _openCitySearch,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const LivePulseDot(size: 6),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            location?.name ?? 'Detecting region…',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white70,
                          size: 20,
                        ),
                      ],
                    ),
                    if (location != null && location.subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 18),
                        child: Text(
                          location.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // °C / °F toggle
          GestureDetector(
            onTap: () => setState(() => _isCelsius = !_isCelsius),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                _isCelsius ? '°C' : '°F',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Search cities',
            onPressed: _openCitySearch,
            icon: const Icon(Icons.search_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Refresh weather',
            onPressed: _weather == null
                ? _initAndLoad
                : () => _loadCity(_weather!.location),
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(WeatherCondition activeCondition, bool activeIsDay) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            AnimatedWeatherEmblem(
              condition: WeatherCondition.partlyCloudy,
              isDay: true,
              size: 82,
            ),
            SizedBox(height: 18),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Loading live weather & atmosphere…',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_error != null && _weather == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: GlassCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 48,
                  color: Colors.white70,
                ),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _initAndLoad,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final data = _weather!;
    return IndexedStack(
      index: _tabIndex,
      children: [
        TodayTab(
          data: data,
          isCelsius: _isCelsius,
          activeCondition: activeCondition,
          activeIsDay: activeIsDay,
          onOpenMap: () => setState(() => _tabIndex = 1),
          onOpenDetails: () => setState(() => _tabIndex = 2),
          onRefresh: () => _loadCity(data.location),
        ),
        LiveMapTab(
          data: data,
          isCelsius: _isCelsius,
          service: _service,
          onSelectLocation: (loc) async {
            await _loadCity(loc);
            if (mounted) setState(() => _tabIndex = 0);
          },
        ),
        DetailsTab(
          data: data,
          isCelsius: _isCelsius,
          previewOverride: _previewCondition,
          previewIsDay: _previewIsDay,
          onPreviewCondition: (condition, isDay) {
            setState(() {
              _previewCondition = condition;
              _previewIsDay = isDay;
            });
          },
        ),
      ],
    );
  }

  Widget _buildGlassNavBar() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          borderRadius: 26,
          tint: const Color(0xFF0B1220),
          blurSigma: 20,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.wb_sunny_rounded,
                label: 'Today',
                selected: _tabIndex == 0,
                onTap: () => setState(() => _tabIndex = 0),
              ),
              _NavItem(
                icon: Icons.radar_rounded,
                label: 'Live Map',
                selected: _tabIndex == 1,
                onTap: () => setState(() => _tabIndex = 1),
              ),
              _NavItem(
                icon: Icons.dashboard_rounded,
                label: 'Details',
                selected: _tabIndex == 2,
                onTap: () => setState(() => _tabIndex = 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: selected
                ? Colors.white.withValues(alpha: 0.20)
                : Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? Colors.white : Colors.white60,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : Colors.white60,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
