import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/weather_models.dart';
import '../widgets/weather_charts.dart';
import '../widgets/weather_glass_card.dart';

class TodayTab extends StatelessWidget {
  final WeatherData data;
  final bool isCelsius;
  final WeatherCondition activeCondition;
  final bool activeIsDay;
  final VoidCallback onOpenMap;
  final VoidCallback onOpenDetails;
  final Future<void> Function() onRefresh;

  const TodayTab({
    super.key,
    required this.data,
    required this.isCelsius,
    required this.activeCondition,
    required this.activeIsDay,
    required this.onOpenMap,
    required this.onOpenDetails,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final cur = data.current;
    final today = data.today;

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: Colors.white,
      backgroundColor: const Color(0xFF1E293B),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
        children: [
          // HERO TEMPERATURE & EMBLEM
          AnimatedEntrance(
            child: Column(
              children: [
                const SizedBox(height: 12),
                AnimatedWeatherEmblem(
                  condition: activeCondition,
                  isDay: activeIsDay,
                  size: 86,
                ),
                const SizedBox(height: 10),
                TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: data.formatTempValue(cur.temperature, isCelsius: isCelsius) - 4,
                    end: data.formatTempValue(cur.temperature, isCelsius: isCelsius),
                  ),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeOutCubic,
                  builder: (_, val, _) {
                    return Text(
                      '${val.round()}°',
                      style: const TextStyle(
                        fontSize: 84,
                        height: 0.96,
                        fontWeight: FontWeight.w200,
                        letterSpacing: -3,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Color(0x44000000),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  cur.description,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _PillBadge(
                      icon: Icons.thermostat_rounded,
                      label:
                          'Feels ${data.formatTemp(cur.apparentTemperature, isCelsius: isCelsius)}',
                    ),
                    if (today != null)
                      _PillBadge(
                        icon: Icons.swap_vert_rounded,
                        label:
                            'H ${data.formatTemp(today.tempMax, isCelsius: isCelsius)}  •  L ${data.formatTemp(today.tempMin, isCelsius: isCelsius)}',
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Updated ${DateFormat('h:mm a').format(data.fetchedAt)} • ${data.timezone}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Colors.white60,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // QUICK METRICS STRIP
          AnimatedEntrance(
            delayMs: 80,
            child: Row(
              children: [
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.water_drop_outlined,
                    label: 'Humidity',
                    value: '${cur.humidity}%',
                    accent: const Color(0xFF38BDF8),
                    onTap: onOpenDetails,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.air_rounded,
                    label: 'Wind',
                    value: '${cur.windSpeed.round()} km/h',
                    accent: const Color(0xFFA7F3D0),
                    onTap: onOpenDetails,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.wb_sunny_outlined,
                    label: 'UV',
                    value: cur.uvIndex.toStringAsFixed(1),
                    accent: const Color(0xFFFDE047),
                    onTap: onOpenDetails,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.visibility_outlined,
                    label: 'Visib.',
                    value: '${cur.visibilityKm.toStringAsFixed(0)} km',
                    accent: const Color(0xFFD8B4FE),
                    onTap: onOpenDetails,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 24-HOUR CURVE
          AnimatedEntrance(
            delayMs: 140,
            child: GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    icon: Icons.show_chart_rounded,
                    title: '24-Hour Forecast',
                    trailing: Text(
                      'Scroll →',
                      style: TextStyle(fontSize: 11, color: Colors.white54),
                    ),
                  ),
                  const SizedBox(height: 12),
                  HourlyTemperatureChart(
                    hourly: data.hourly,
                    isCelsius: isCelsius,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // LIVE RADAR MAP CTA
          AnimatedEntrance(
            delayMs: 200,
            child: GlassCard(
              onTap: onOpenMap,
              padding: const EdgeInsets.all(16),
              tint: const Color(0xFF0EA5E9),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0284C7), Color(0xFF2563EB)],
                      ),
                    ),
                    child: const Icon(Icons.radar_rounded,
                        color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            LivePulseDot(size: 6),
                            SizedBox(width: 4),
                            Text(
                              'Live Radar Map',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'View animated rain radar & tap anywhere around ${data.location.name}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // SUNRISE / SUNSET ARC
          if (today != null) ...[
            AnimatedEntrance(
              delayMs: 250,
              child: GlassCard(
                child: Column(
                  children: [
                    const SectionHeader(
                      icon: Icons.wb_twilight_rounded,
                      title: 'Sun Trajectory',
                    ),
                    const SizedBox(height: 10),
                    SunriseSunsetArc(
                      now: cur.time,
                      sunrise: today.sunrise,
                      sunset: today.sunset,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 7-DAY FORECAST PREVIEW
          if (data.daily.isNotEmpty)
            AnimatedEntrance(
              delayMs: 300,
              child: GlassCard(
                child: Column(
                  children: [
                    SectionHeader(
                      icon: Icons.calendar_today_rounded,
                      title: '7-Day Outlook',
                      trailing: GestureDetector(
                        onTap: onOpenDetails,
                        child: const Text(
                          'Details',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF7DD3FC),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._buildDailyRows(data, isCelsius),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildDailyRows(WeatherData data, bool isCelsius) {
    final weekMin = data.daily.map((d) => d.tempMin).reduce(math.min);
    final weekMax = data.daily.map((d) => d.tempMax).reduce(math.max);
    final span = math.max(1.0, weekMax - weekMin);

    return List.generate(data.daily.length, (i) {
      final d = data.daily[i];
      final label = i == 0 ? 'Today' : DateFormat('EEE').format(d.date);
      final startFrac = ((d.tempMin - weekMin) / span).clamp(0.0, 1.0);
      final endFrac = ((d.tempMax - weekMin) / span).clamp(0.0, 1.0);

      return Padding(
        padding: EdgeInsets.only(bottom: i == data.daily.length - 1 ? 0 : 12),
        child: Row(
          children: [
            SizedBox(
              width: 50,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(
              width: 56,
              child: Row(
                children: [
                  Icon(
                    d.condition.iconFor(isDay: true),
                    size: 19,
                    color: d.condition.accentColor,
                  ),
                  const SizedBox(width: 4),
                  if (d.precipitationProbabilityMax >= 15)
                    Text(
                      '${d.precipitationProbabilityMax}%',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7DD3FC),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 34,
              child: Text(
                data.formatTemp(d.tempMin, isCelsius: isCelsius),
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13.5, color: Colors.white60),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (_, constraints) {
                  final total = constraints.maxWidth;
                  final left = total * startFrac;
                  final width = math.max(10.0, total * (endFrac - startFrac));
                  return Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: left,
                          width: width,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF38BDF8),
                                  Color(0xFFFDE047),
                                  Color(0xFFFB923C),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 34,
              child: Text(
                data.formatTemp(d.tempMax, isCelsius: isCelsius),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _PillBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PillBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  const _QuickStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      borderRadius: 18,
      child: Column(
        children: [
          Icon(icon, size: 19, color: accent),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: Colors.white60),
          ),
        ],
      ),
    );
  }
}
