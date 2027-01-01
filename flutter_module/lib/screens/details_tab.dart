import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/weather_models.dart';
import '../widgets/weather_charts.dart';
import '../widgets/weather_glass_card.dart';

class DetailsTab extends StatefulWidget {
  final WeatherData data;
  final bool isCelsius;
  final WeatherCondition? previewOverride;
  final bool? previewIsDay;
  final void Function(WeatherCondition? condition, bool? isDay)
      onPreviewCondition;

  const DetailsTab({
    super.key,
    required this.data,
    required this.isCelsius,
    required this.previewOverride,
    required this.previewIsDay,
    required this.onPreviewCondition,
  });

  @override
  State<DetailsTab> createState() => _DetailsTabState();
}

class _DetailsTabState extends State<DetailsTab> {
  int? _expandedDay;

  @override
  Widget build(BuildContext context) {
    final cur = widget.data.current;
    final aq = widget.data.airQuality;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
      children: [
        // AIR QUALITY
        if (aq != null) ...[
          AnimatedEntrance(
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    icon: Icons.air_rounded,
                    title: 'Air Quality Index',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${aq.usAqi}',
                        style: const TextStyle(
                          fontSize: 38,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: aq.color.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: aq.color.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Text(
                            aq.category,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: aq.color,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    aq.advice,
                    style: const TextStyle(fontSize: 12.5, color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  // AQI Gradient bar
                  LayoutBuilder(
                    builder: (_, c) {
                      final norm = (aq.usAqi / 300.0).clamp(0.0, 1.0);
                      return SizedBox(
                        height: 14,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: 6,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF4ADE80),
                                    Color(0xFFFACC15),
                                    Color(0xFFFB923C),
                                    Color(0xFFF87171),
                                    Color(0xFFC084FC),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: (c.maxWidth - 12) * norm,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.black54),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _PollutantChip(label: 'PM2.5', value: aq.pm25.toStringAsFixed(1)),
                      const SizedBox(width: 8),
                      _PollutantChip(label: 'PM10', value: aq.pm10.toStringAsFixed(1)),
                      const SizedBox(width: 8),
                      _PollutantChip(label: 'O₃', value: '${aq.ozone.round()}'),
                      const SizedBox(width: 8),
                      _PollutantChip(label: 'NO₂', value: aq.nitrogenDioxide.toStringAsFixed(1)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // UV & WIND ROW
        AnimatedEntrance(
          delayMs: 70,
          child: Row(
            children: [
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const SectionHeader(
                        icon: Icons.wb_sunny_outlined,
                        title: 'UV Index',
                      ),
                      const SizedBox(height: 6),
                      UvIndexGauge(uvIndex: cur.uvIndex),
                      const SizedBox(height: 2),
                      Text(
                        _uvAdvice(cur.uvIndex),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 11, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const SectionHeader(
                        icon: Icons.explore_outlined,
                        title: 'Wind',
                      ),
                      const SizedBox(height: 6),
                      WindCompass(
                        directionDeg: cur.windDirection,
                        windSpeed: cur.windSpeed,
                        compassLabel: cur.compassDirection,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Gusts ${cur.windGusts.round()} km/h',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // HUMIDITY & PRESSURE ROW
        AnimatedEntrance(
          delayMs: 130,
          child: Row(
            children: [
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const SectionHeader(
                        icon: Icons.water_drop_outlined,
                        title: 'Humidity',
                      ),
                      const SizedBox(height: 14),
                      HumidityWaveGauge(humidity: cur.humidity),
                      const SizedBox(height: 14),
                      Text(
                        'Dew point ${widget.data.formatTemp(cur.dewPoint, isCelsius: widget.isCelsius)}',
                        style: const TextStyle(
                            fontSize: 11.5, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const SectionHeader(
                        icon: Icons.speed_rounded,
                        title: 'Pressure',
                      ),
                      const SizedBox(height: 6),
                      PressureGauge(pressure: cur.pressure),
                      const SizedBox(height: 2),
                      Text(
                        'Mean sea level',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // VISIBILITY, CLOUD COVER & PRECIPITATION
        AnimatedEntrance(
          delayMs: 180,
          child: GlassCard(
            child: Column(
              children: [
                const SectionHeader(
                  icon: Icons.cloud_queue_rounded,
                  title: 'Atmosphere & Precipitation',
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _MiniMetric(
                      label: 'Visibility',
                      value: '${cur.visibilityKm.toStringAsFixed(1)} km',
                      icon: Icons.visibility_outlined,
                    ),
                    _MiniMetric(
                      label: 'Cloud Cover',
                      value: '${cur.cloudCover}%',
                      icon: Icons.cloud_outlined,
                    ),
                    _MiniMetric(
                      label: 'Precip.',
                      value: '${cur.precipitation.toStringAsFixed(1)} mm',
                      icon: Icons.umbrella_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _MiniMetric(
                      label: 'Rain',
                      value: '${cur.rain.toStringAsFixed(1)} mm',
                      icon: Icons.water_drop_outlined,
                    ),
                    _MiniMetric(
                      label: 'Showers',
                      value: '${cur.showers.toStringAsFixed(1)} mm',
                      icon: Icons.grain_rounded,
                    ),
                    _MiniMetric(
                      label: 'Snowfall',
                      value: '${cur.snowfall.toStringAsFixed(1)} cm',
                      icon: Icons.ac_unit_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // EXPANDABLE 7-DAY FORECAST
        AnimatedEntrance(
          delayMs: 220,
          child: GlassCard(
            child: Column(
              children: [
                const SectionHeader(
                  icon: Icons.calendar_month_rounded,
                  title: '7-Day Breakdown',
                ),
                const SizedBox(height: 8),
                ...List.generate(widget.data.daily.length, (i) {
                  final d = widget.data.daily[i];
                  final expanded = _expandedDay == i;
                  final dayLabel = i == 0
                      ? 'Today'
                      : DateFormat('EEEE').format(d.date);
                  return Column(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() => _expandedDay = expanded ? null : i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                d.condition.iconFor(isDay: true),
                                size: 22,
                                color: d.condition.accentColor,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dayLabel,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      d.description,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${widget.data.formatTemp(d.tempMax, isCelsius: widget.isCelsius)} / ${widget.data.formatTemp(d.tempMin, isCelsius: widget.isCelsius)}',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                expanded
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded,
                                color: Colors.white54,
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 220),
                        crossFadeState: expanded
                            ? CrossFadeState.showSecond
                            : CrossFadeState.showFirst,
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _MiniDetail(
                                    label: 'Rain',
                                    value:
                                        '${d.precipitationProbabilityMax}% (${d.precipitationSum.toStringAsFixed(1)}mm)'),
                                _MiniDetail(
                                    label: 'UV Max',
                                    value: d.uvIndexMax.toStringAsFixed(1)),
                                _MiniDetail(
                                    label: 'Wind',
                                    value: '${d.windSpeedMax.round()} km/h'),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (i != widget.data.daily.length - 1)
                        Divider(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // WEATHER ANIMATION PREVIEW STRIP
        AnimatedEntrance(
          delayMs: 260,
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(
                  icon: Icons.auto_awesome_rounded,
                  title: 'Preview Weather Animations',
                ),
                const SizedBox(height: 6),
                const Text(
                  'Try any live atmospheric backdrop right away:',
                  style: TextStyle(fontSize: 12, color: Colors.white60),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PreviewChip(
                      label: 'Live',
                      icon: Icons.sensors_rounded,
                      selected: widget.previewOverride == null,
                      onTap: () => widget.onPreviewCondition(null, null),
                    ),
                    _PreviewChip(
                      label: 'Sunny',
                      icon: Icons.wb_sunny_rounded,
                      selected: widget.previewOverride == WeatherCondition.clear &&
                          widget.previewIsDay == true,
                      onTap: () => widget.onPreviewCondition(
                          WeatherCondition.clear, true),
                    ),
                    _PreviewChip(
                      label: 'Night',
                      icon: Icons.nightlight_round,
                      selected: widget.previewOverride == WeatherCondition.clear &&
                          widget.previewIsDay == false,
                      onTap: () => widget.onPreviewCondition(
                          WeatherCondition.clear, false),
                    ),
                    _PreviewChip(
                      label: 'Cloudy',
                      icon: Icons.cloud_rounded,
                      selected:
                          widget.previewOverride == WeatherCondition.cloudy,
                      onTap: () => widget.onPreviewCondition(
                          WeatherCondition.cloudy, true),
                    ),
                    _PreviewChip(
                      label: 'Rain',
                      icon: Icons.water_drop_rounded,
                      selected:
                          widget.previewOverride == WeatherCondition.heavyRain,
                      onTap: () => widget.onPreviewCondition(
                          WeatherCondition.heavyRain, false),
                    ),
                    _PreviewChip(
                      label: 'Storm',
                      icon: Icons.thunderstorm_rounded,
                      selected: widget.previewOverride ==
                          WeatherCondition.thunderstorm,
                      onTap: () => widget.onPreviewCondition(
                          WeatherCondition.thunderstorm, false),
                    ),
                    _PreviewChip(
                      label: 'Snow',
                      icon: Icons.ac_unit_rounded,
                      selected: widget.previewOverride == WeatherCondition.snow,
                      onTap: () => widget.onPreviewCondition(
                          WeatherCondition.snow, false),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _uvAdvice(double uv) {
    if (uv < 3) return 'No protection needed';
    if (uv < 6) return 'Wear sunglasses & SPF 30+';
    if (uv < 8) return 'Seek shade midday';
    if (uv < 11) return 'Extra protection required';
    return 'Avoid direct sun';
  }
}

class _PollutantChip extends StatelessWidget {
  final String label;
  final String value;

  const _PollutantChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF7DD3FC)),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: Colors.white60),
          ),
        ],
      ),
    );
  }
}

class _MiniDetail extends StatelessWidget {
  final String label;
  final String value;

  const _MiniDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: Colors.white60),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class _PreviewChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PreviewChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF38BDF8).withValues(alpha: 0.35)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? const Color(0xFF7DD3FC)
                : Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
