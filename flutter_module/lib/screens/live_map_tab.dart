import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import '../models/weather_models.dart';
import '../services/weather_service.dart';
import '../widgets/weather_glass_card.dart';

enum _BaseLayer { dark, light, street }

enum WeatherOverlayLayer {
  rainRadar('Live Rain Radar (RainViewer)', 'rainviewer', isAnimated: true),
  owmPrecipitation('Precipitation Map (OpenWeatherMap)', 'precipitation_new', isAnimated: true),
  owmClouds('Clouds Map (OpenWeatherMap)', 'clouds_new', isAnimated: true),
  owmTemperature('Temperature Map (OpenWeatherMap)', 'temp_new', isAnimated: true),
  owmWind('Wind Speed Map (OpenWeatherMap)', 'wind_new', isAnimated: true),
  owmPressure('Pressure Map (OpenWeatherMap)', 'pressure_new', isAnimated: true);

  final String label;
  final String layerId;
  final bool isAnimated;

  const WeatherOverlayLayer(this.label, this.layerId, {required this.isAnimated});
}

class LiveMapTab extends StatefulWidget {
  final WeatherData data;
  final bool isCelsius;
  final WeatherService service;
  final ValueChanged<CityLocation> onSelectLocation;

  const LiveMapTab({
    super.key,
    required this.data,
    required this.isCelsius,
    required this.service,
    required this.onSelectLocation,
  });

  @override
  State<LiveMapTab> createState() => _LiveMapTabState();
}

class _LiveMapTabState extends State<LiveMapTab> {
  final MapController _mapController = MapController();
  RadarData? _radar;
  bool _loadingRadar = true;
  bool _showRadar = true;
  bool _isPlaying = true;
  double _radarOpacity = 0.72;
  int _frameIndex = 0;
  _BaseLayer _baseLayer = _BaseLayer.dark;
  WeatherOverlayLayer _selectedOverlay = WeatherOverlayLayer.rainRadar;
  String _owmApiKey = WeatherApiConfig.openWeatherMapApiKey;
  Timer? _animTimer;

  // Tap-to-inspect pin state
  LatLng? _pinnedPoint;
  WeatherData? _pinnedWeather;
  bool _loadingPin = false;

  @override
  void initState() {
    super.initState();
    _loadRadar();
  }

  @override
  void didUpdateWidget(covariant LiveMapTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.location != widget.data.location) {
      _mapController.move(
        LatLng(
          widget.data.location.latitude,
          widget.data.location.longitude,
        ),
        7.5,
      );
      setState(() {
        _pinnedPoint = null;
        _pinnedWeather = null;
      });
    }
  }

  @override
  void dispose() {
    _animTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRadar() async {
    setState(() => _loadingRadar = true);
    final radar = await widget.service.fetchRadarData();
    if (!mounted) return;
    setState(() {
      _radar = radar;
      _loadingRadar = false;
      if (radar != null && radar.frames.isNotEmpty) {
        _frameIndex = (radar.frames.length - 1).clamp(0, radar.frames.length - 1);
      }
    });
    _syncPlaybackTimer();
  }

  void _syncPlaybackTimer() {
    _animTimer?.cancel();
    if (_isPlaying &&
        _showRadar &&
        _selectedOverlay == WeatherOverlayLayer.rainRadar &&
        _radar != null &&
        _radar!.frames.length > 1) {
      _animTimer = Timer.periodic(const Duration(milliseconds: 950), (_) {
        if (!mounted || _radar == null) return;
        setState(() {
          _frameIndex = (_frameIndex + 1) % _radar!.frames.length;
        });
      });
    }
  }

  void _togglePlay() {
    setState(() => _isPlaying = !_isPlaying);
    _syncPlaybackTimer();
  }

  Future<void> _onMapTap(TapPosition _, LatLng latLng) async {
    setState(() {
      _pinnedPoint = latLng;
      _loadingPin = true;
      _pinnedWeather = null;
    });
    try {
      final loc =
          await widget.service.describeCoordinate(latLng.latitude, latLng.longitude);
      final w = await widget.service.fetchWeather(loc);
      if (!mounted) return;
      setState(() {
        _pinnedWeather = w;
        _loadingPin = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPin = false);
    }
  }

  String get _baseTileUrl => switch (_baseLayer) {
        _BaseLayer.dark =>
          'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}@2x.png',
        _BaseLayer.light =>
          'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
        _BaseLayer.street => 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      };

  List<String> get _baseSubdomains => switch (_baseLayer) {
        _BaseLayer.street => const [],
        _ => const ['a', 'b', 'c', 'd'],
      };

  void _showWeatherLayersSheet() {
    final textController = TextEditingController(text: _owmApiKey);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Weather Map Overlays & API Key',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Select Live Overlay Layer:',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...WeatherOverlayLayer.values.map((overlay) {
                    final isSelected = _selectedOverlay == overlay;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        overlay.isAnimated
                            ? Icons.radar_rounded
                            : Icons.map_rounded,
                        color: isSelected
                            ? const Color(0xFF38BDF8)
                            : Colors.white54,
                      ),
                      title: Text(
                        overlay.label,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white70,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle_rounded,
                              color: Color(0xFF38BDF8))
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedOverlay = overlay;
                        });
                        setSheetState(() {});
                        _syncPlaybackTimer();
                      },
                    );
                  }),
                  const Divider(color: Colors.white24, height: 24),
                  const Text(
                    'OpenWeatherMap API Key (Free Online Key):',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Used for OpenWeatherMap tile layers (Precipitation, Clouds, Temp, Wind, Pressure). A free default key is pre-filled below.',
                    style: TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: textController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white10,
                      hintText: 'Enter OpenWeatherMap API Key',
                      hintStyle: const TextStyle(color: Colors.white38),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.restart_alt_rounded,
                            color: Color(0xFF7DD3FC)),
                        tooltip: 'Reset to free default API key',
                        onPressed: () {
                          textController.text =
                              WeatherApiConfig.openWeatherMapApiKey;
                          setState(() {
                            _owmApiKey = WeatherApiConfig.openWeatherMapApiKey;
                          });
                          setSheetState(() {});
                        },
                      ),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _owmApiKey = val.trim();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0284C7),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        setState(() {
                          _owmApiKey = textController.text.trim();
                        });
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'Apply Settings',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cityLatLng = LatLng(
      widget.data.location.latitude,
      widget.data.location.longitude,
    );
    final activeFrame = (_radar != null && _radar!.frames.isNotEmpty)
        ? _radar!.frames[_frameIndex.clamp(0, _radar!.frames.length - 1)]
        : null;

    final isRainViewer = _selectedOverlay == WeatherOverlayLayer.rainRadar;
    final owmTileUrl = WeatherApiConfig.getOwmTileUrl(
      _selectedOverlay.layerId,
      customKey: _owmApiKey,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 92),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: cityLatLng,
                initialZoom: 7.5,
                minZoom: 2.0,
                maxZoom: 15.0,
                onTap: _onMapTap,
                backgroundColor: const Color(0xFF0B1220),
              ),
              children: [
                TileLayer(
                  key: ValueKey(_baseLayer),
                  urlTemplate: _baseTileUrl,
                  subdomains: _baseSubdomains,
                  userAgentPackageName: 'com.example.sample1',
                  maxZoom: 19,
                ),
                if (_showRadar && isRainViewer && activeFrame != null && _radar != null)
                  TileLayer(
                    key: ValueKey(activeFrame.time),
                    urlTemplate: _radar!.tileUrlFor(activeFrame),
                    userAgentPackageName: 'com.example.sample1',
                    maxNativeZoom: 7,
                    maxZoom: 19,
                    tileBuilder: (context, tileWidget, tile) {
                      return Opacity(
                        opacity: _radarOpacity,
                        child: tileWidget,
                      );
                    },
                  ),
                if (_showRadar && !isRainViewer)
                  TileLayer(
                    key: ValueKey('${_selectedOverlay.layerId}_$_owmApiKey'),
                    urlTemplate: owmTileUrl,
                    userAgentPackageName: 'com.example.sample1',
                    maxZoom: 19,
                    tileBuilder: (context, tileWidget, tile) {
                      return Opacity(
                        opacity: _radarOpacity,
                        child: tileWidget,
                      );
                    },
                  ),
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: cityLatLng,
                      radius: 26,
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.16),
                      borderColor:
                          const Color(0xFF38BDF8).withValues(alpha: 0.55),
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: cityLatLng,
                      width: 118,
                      height: 60,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF38BDF8),
                                width: 1.1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  widget.data.current.condition
                                      .iconFor(isDay: widget.data.current.isDay),
                                  size: 13,
                                  color: widget
                                      .data.current.condition.accentColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  widget.data.formatTemp(
                                    widget.data.current.temperature,
                                    isCelsius: widget.isCelsius,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const LivePulseDot(
                            color: Color(0xFF38BDF8),
                            size: 8,
                          ),
                        ],
                      ),
                    ),
                    if (_pinnedPoint != null)
                      Marker(
                        point: _pinnedPoint!,
                        width: 34,
                        height: 34,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: Color(0xFFFFB74D),
                          size: 34,
                        ),
                      ),
                  ],
                ),
              ],
            ),

            // TOP-LEFT BADGE
            Positioned(
              top: 12,
              left: 12,
              right: 68,
              child: Align(
                alignment: Alignment.centerLeft,
                child: GlassCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  borderRadius: 16,
                  tint: const Color(0xFF0F172A),
                  blurSigma: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LivePulseDot(
                        color: isRainViewer
                            ? (activeFrame?.isNowcast == true
                                ? const Color(0xFFFACC15)
                                : const Color(0xFF4ADE80))
                            : const Color(0xFF38BDF8),
                        size: 6,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          isRainViewer
                              ? (_loadingRadar
                                  ? 'Loading live radar…'
                                  : activeFrame != null
                                      ? '${activeFrame.isNowcast ? 'FORECAST' : 'RADAR'} • ${DateFormat('h:mm a').format(activeFrame.dateTime)}'
                                      : 'Tap map to inspect weather')
                              : _selectedOverlay.label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // RIGHT FLOATING MAP CONTROLS
            Positioned(
              top: 12,
              right: 12,
              child: Column(
                children: [
                  _MapIconButton(
                    icon: Icons.layers_rounded,
                    tooltip: 'Switch map style',
                    onTap: () {
                      setState(() {
                        _baseLayer = _BaseLayer
                            .values[(_baseLayer.index + 1) % _BaseLayer.values.length];
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  _MapIconButton(
                    icon: Icons.map_rounded,
                    tooltip: 'Weather Map Layers & API Key',
                    active: !_selectedOverlay.isAnimated,
                    onTap: _showWeatherLayersSheet,
                  ),
                  const SizedBox(height: 8),
                  _MapIconButton(
                    icon: _showRadar
                        ? Icons.grain_rounded
                        : Icons.grain_outlined,
                    active: _showRadar,
                    tooltip: 'Toggle weather overlay',
                    onTap: () {
                      setState(() => _showRadar = !_showRadar);
                      _syncPlaybackTimer();
                    },
                  ),
                  const SizedBox(height: 8),
                  _MapIconButton(
                    icon: Icons.my_location_rounded,
                    tooltip: 'Center on city',
                    onTap: () => _mapController.move(cityLatLng, 7.5),
                  ),
                  const SizedBox(height: 8),
                  _MapIconButton(
                    icon: Icons.add_rounded,
                    tooltip: 'Zoom in',
                    onTap: () => _mapController.move(
                      _mapController.camera.center,
                      (_mapController.camera.zoom + 1).clamp(2.0, 15.0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _MapIconButton(
                    icon: Icons.remove_rounded,
                    tooltip: 'Zoom out',
                    onTap: () => _mapController.move(
                      _mapController.camera.center,
                      (_mapController.camera.zoom - 1).clamp(2.0, 15.0),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _MapIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh radar',
                    onTap: _loadRadar,
                  ),
                ],
              ),
            ),

            // BOTTOM: PINNED WEATHER + RADAR TIMELINE SCRUBBER
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_loadingPin || _pinnedWeather != null) ...[
                    _PinnedWeatherCard(
                      loading: _loadingPin,
                      weather: _pinnedWeather,
                      isCelsius: widget.isCelsius,
                      onClose: () => setState(() {
                        _pinnedPoint = null;
                        _pinnedWeather = null;
                      }),
                      onUseCity: _pinnedWeather == null
                          ? null
                          : () {
                              widget.onSelectLocation(_pinnedWeather!.location);
                            },
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (isRainViewer && _radar != null && _radar!.frames.isNotEmpty)
                    GlassCard(
                      padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
                      borderRadius: 20,
                      tint: const Color(0xFF0F172A),
                      blurSigma: 16,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: _togglePlay,
                                icon: Icon(
                                  _isPlaying
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_fill_rounded,
                                  color: const Color(0xFF38BDF8),
                                  size: 32,
                                ),
                              ),
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 3,
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 6,
                                    ),
                                  ),
                                  child: Slider(
                                    min: 0,
                                    max: (_radar!.frames.length - 1).toDouble(),
                                    divisions: _radar!.frames.length > 1
                                        ? _radar!.frames.length - 1
                                        : null,
                                    value: _frameIndex
                                        .clamp(0, _radar!.frames.length - 1)
                                        .toDouble(),
                                    activeColor: const Color(0xFF38BDF8),
                                    inactiveColor: Colors.white24,
                                    onChanged: (v) {
                                      setState(() {
                                        _isPlaying = false;
                                        _frameIndex = v.round();
                                      });
                                      _syncPlaybackTimer();
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                activeFrame != null
                                    ? DateFormat('HH:mm')
                                        .format(activeFrame.dateTime)
                                    : '',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          // Radar legend + opacity
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              children: [
                                const Text(
                                  'Light',
                                  style: TextStyle(
                                      fontSize: 10, color: Colors.white60),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Container(
                                    height: 5,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(99),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF38BDF8),
                                          Color(0xFF22C55E),
                                          Color(0xFFFACC15),
                                          Color(0xFFF97316),
                                          Color(0xFFEF4444),
                                          Color(0xFFA855F7),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'Extreme',
                                  style: TextStyle(
                                      fontSize: 10, color: Colors.white60),
                                ),
                                const SizedBox(width: 12),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _radarOpacity = _radarOpacity >= 0.9
                                          ? 0.4
                                          : (_radarOpacity + 0.25)
                                              .clamp(0.4, 0.95);
                                    });
                                  },
                                  child: Text(
                                    '${(_radarOpacity * 100).round()}%',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF7DD3FC),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  const _MapIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF0284C7).withValues(alpha: 0.9)
                : const Color(0xFF0F172A).withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: active
                  ? const Color(0xFF7DD3FC)
                  : Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

class _PinnedWeatherCard extends StatelessWidget {
  final bool loading;
  final WeatherData? weather;
  final bool isCelsius;
  final VoidCallback onClose;
  final VoidCallback? onUseCity;

  const _PinnedWeatherCard({
    required this.loading,
    required this.weather,
    required this.isCelsius,
    required this.onClose,
    this.onUseCity,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      borderRadius: 18,
      tint: const Color(0xFF0F172A),
      blurSigma: 14,
      child: loading
          ? Row(
              children: const [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 12),
                Text(
                  'Fetching live weather for pin…',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            )
          : weather == null
              ? const SizedBox.shrink()
              : Row(
                  children: [
                    Icon(
                      weather!.current.condition
                          .iconFor(isDay: weather!.current.isDay),
                      color: weather!.current.condition.accentColor,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            weather!.location.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${weather!.formatTemp(weather!.current.temperature, isCelsius: isCelsius)} • ${weather!.current.description} • ${weather!.current.humidity}% RH',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onUseCity != null)
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF7DD3FC),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: onUseCity,
                        child: const Text('Select'),
                      ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded,
                          size: 18, color: Colors.white60),
                    ),
                  ],
                ),
    );
  }
}
