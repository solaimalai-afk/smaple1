import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/weather_models.dart';

/// Smooth scrollable 24-hour temperature curve with precip-probability bars.
class HourlyTemperatureChart extends StatelessWidget {
  final List<HourlyForecast> hourly;
  final bool isCelsius;

  const HourlyTemperatureChart({
    super.key,
    required this.hourly,
    required this.isCelsius,
  });

  double _val(double c) => isCelsius ? c : (c * 9 / 5) + 32;

  @override
  Widget build(BuildContext context) {
    if (hourly.isEmpty) {
      return const SizedBox(height: 140, child: Center(child: Text('No data')));
    }

    const itemWidth = 62.0;
    final totalWidth = math.max(itemWidth * hourly.length, 320.0);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: SizedBox(
        width: totalWidth,
        height: 196,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 52,
              height: 82,
              child: CustomPaint(
                painter: _HourlyCurvePainter(
                  hourly: hourly,
                  isCelsius: isCelsius,
                ),
              ),
            ),
            Row(
              children: List.generate(hourly.length, (i) {
                final h = hourly[i];
                final isNow = i == 0;
                final timeLabel =
                    isNow ? 'Now' : DateFormat('ha').format(h.time);
                final temp = _val(h.temperature).round();
                return SizedBox(
                  width: itemWidth,
                  child: Column(
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        timeLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight:
                              isNow ? FontWeight.w800 : FontWeight.w500,
                          color: isNow ? Colors.white : Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$temp°',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isNow ? const Color(0xFFFFE082) : Colors.white,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        h.condition.iconFor(isDay: h.isDay),
                        size: 20,
                        color: h.condition.accentColor,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        h.precipitationProbability > 0
                            ? '${h.precipitationProbability}%'
                            : '—',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: h.precipitationProbability > 0
                              ? const Color(0xFF7DD3FC)
                              : Colors.white38,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _HourlyCurvePainter extends CustomPainter {
  final List<HourlyForecast> hourly;
  final bool isCelsius;

  _HourlyCurvePainter({required this.hourly, required this.isCelsius});

  double _val(double c) => isCelsius ? c : (c * 9 / 5) + 32;

  @override
  void paint(Canvas canvas, Size size) {
    if (hourly.length < 2) return;

    final values = hourly.map((e) => _val(e.temperature)).toList();
    var minV = values.reduce(math.min);
    var maxV = values.reduce(math.max);
    if ((maxV - minV).abs() < 1) {
      minV -= 1;
      maxV += 1;
    }

    final stepX = size.width / hourly.length;
    final points = <Offset>[];
    for (var i = 0; i < hourly.length; i++) {
      final norm = (values[i] - minV) / (maxV - minV);
      final x = stepX * i + stepX / 2;
      final y = size.height - 18 - norm * (size.height - 34);
      points.add(Offset(x, y));

      // Subtle precip bar behind curve
      final prob = hourly[i].precipitationProbability / 100.0;
      if (prob > 0.04) {
        final barH = prob * 28.0;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 5, size.height - barH, 10, barH),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.28),
        );
      }
    }

    // Smooth cubic path
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFFFD54F).withValues(alpha: 0.34),
            const Color(0xFF38BDF8).withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFE082), Color(0xFF64B5F6)],
        ).createShader(Offset.zero & size),
    );

    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      if (i == 0) {
        canvas.drawCircle(
          pt,
          8,
          Paint()..color = const Color(0xFFFFE082).withValues(alpha: 0.32),
        );
        canvas.drawCircle(pt, 4.5, Paint()..color = Colors.white);
      } else {
        canvas.drawCircle(
          pt,
          2.6,
          Paint()..color = Colors.white.withValues(alpha: 0.78),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyCurvePainter old) =>
      old.hourly != hourly || old.isCelsius != isCelsius;
}

/// Animated UV Index arc gauge.
class UvIndexGauge extends StatelessWidget {
  final double uvIndex;

  const UvIndexGauge({super.key, required this.uvIndex});

  String get _label {
    if (uvIndex < 3) return 'Low';
    if (uvIndex < 6) return 'Moderate';
    if (uvIndex < 8) return 'High';
    if (uvIndex < 11) return 'Very High';
    return 'Extreme';
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: (uvIndex / 12.0).clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, progress, _) {
        return SizedBox(
          height: 112,
          child: CustomPaint(
            painter: _ArcGaugePainter(
              progress: progress,
              gradientColors: const [
                Color(0xFF4ADE80),
                Color(0xFFFACC15),
                Color(0xFFFB923C),
                Color(0xFFF87171),
                Color(0xFFC084FC),
              ],
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 14),
                  Text(
                    uvIndex.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    _label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Animated barometric pressure arc gauge (960 - 1060 hPa).
class PressureGauge extends StatelessWidget {
  final double pressure;

  const PressureGauge({super.key, required this.pressure});

  String get _state {
    if (pressure < 1005) return 'Low';
    if (pressure > 1022) return 'High';
    return 'Normal';
  }

  @override
  Widget build(BuildContext context) {
    final norm = ((pressure - 960) / 100.0).clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.5, end: norm),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, progress, _) {
        return SizedBox(
          height: 112,
          child: CustomPaint(
            painter: _ArcGaugePainter(
              progress: progress,
              gradientColors: const [
                Color(0xFF38BDF8),
                Color(0xFF818CF8),
                Color(0xFFE879F9),
              ],
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    pressure.round().toString(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'hPa • $_state',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  final double progress;
  final List<Color> gradientColors;

  _ArcGaugePainter({required this.progress, required this.gradientColors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.66);
    final radius = math.min(size.width, size.height) * 0.44;
    const startAngle = math.pi * 0.80;
    const sweepTotal = math.pi * 1.40;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Track
    canvas.drawArc(
      rect,
      startAngle,
      sweepTotal,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.14),
    );

    // Colored arc
    canvas.drawArc(
      rect,
      startAngle,
      sweepTotal,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepTotal,
          colors: gradientColors,
          transform: const GradientRotation(0),
        ).createShader(rect),
    );

    // Indicator dot
    final angle = startAngle + sweepTotal * progress;
    final dot = Offset(
      center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius,
    );
    canvas.drawCircle(
      dot,
      9,
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawCircle(dot, 6.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter old) =>
      old.progress != progress;
}

/// Animated Wind Compass Rose pointing to the live bearing.
class WindCompass extends StatelessWidget {
  final int directionDeg;
  final double windSpeed;
  final String compassLabel;

  const WindCompass({
    super.key,
    required this.directionDeg,
    required this.windSpeed,
    required this.compassLabel,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: directionDeg.toDouble()),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutBack,
      builder: (_, deg, _) {
        return SizedBox(
          width: 112,
          height: 112,
          child: CustomPaint(
            painter: _CompassPainter(angleDeg: deg),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    windSpeed.round().toString(),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'km/h $compassLabel',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double angleDeg;

  _CompassPainter({required this.angleDeg});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * 0.44;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.22),
    );

    // Tick marks
    final tickPaint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 36; i++) {
      final a = (i / 36) * math.pi * 2;
      final major = i % 9 == 0;
      tickPaint
        ..strokeWidth = major ? 2.2 : 1.0
        ..color = Colors.white.withValues(alpha: major ? 0.8 : 0.28);
      final inner = radius - (major ? 8 : 4.5);
      canvas.drawLine(
        Offset(center.dx + math.cos(a) * inner, center.dy + math.sin(a) * inner),
        Offset(center.dx + math.cos(a) * radius, center.dy + math.sin(a) * radius),
        tickPaint,
      );
    }

    // Cardinal letters
    const labels = {'N': -90.0, 'E': 0.0, 'S': 90.0, 'W': 180.0};
    labels.forEach((txt, d) {
      final a = d * math.pi / 180;
      final pos = Offset(
        center.dx + math.cos(a) * (radius - 16),
        center.dy + math.sin(a) * (radius - 16),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: txt,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: txt == 'N' ? const Color(0xFFFF8A80) : Colors.white70,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    });

    // Rotating pointer needle
    final rad = (angleDeg - 90) * math.pi / 180;
    final tip = Offset(
      center.dx + math.cos(rad) * (radius - 5),
      center.dy + math.sin(rad) * (radius - 5),
    );
    final tail = Offset(
      center.dx - math.cos(rad) * (radius - 16),
      center.dy - math.sin(rad) * (radius - 16),
    );
    canvas.drawLine(
      tail,
      tip,
      Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF38BDF8).withValues(alpha: 0.7),
    );
    canvas.drawCircle(tip, 4.5, Paint()..color = const Color(0xFFFFE082));
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) => old.angleDeg != angleDeg;
}

/// Animated Sunrise / Sunset solar trajectory arc.
class SunriseSunsetArc extends StatelessWidget {
  final DateTime now;
  final DateTime sunrise;
  final DateTime sunset;

  const SunriseSunsetArc({
    super.key,
    required this.now,
    required this.sunrise,
    required this.sunset,
  });

  @override
  Widget build(BuildContext context) {
    final totalMinutes = math.max(1, sunset.difference(sunrise).inMinutes);
    final elapsed = now.difference(sunrise).inMinutes;
    final progress = (elapsed / totalMinutes).clamp(0.0, 1.0);
    final isDayNow = elapsed >= 0 && elapsed <= totalMinutes;
    final fmt = DateFormat('h:mm a');

    return Column(
      children: [
        SizedBox(
          height: 82,
          width: double.infinity,
          child: CustomPaint(
            painter: _SolarArcPainter(progress: progress, isDay: isDayNow),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sunrise',
                    style: TextStyle(fontSize: 11, color: Colors.white60)),
                Text(fmt.format(sunrise),
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
            Text(
              isDayNow
                  ? '${((1 - progress) * totalMinutes / 60).floor()}h ${((1 - progress) * totalMinutes % 60).round()}m left'
                  : 'Sun below horizon',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFFFE082),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Sunset',
                    style: TextStyle(fontSize: 11, color: Colors.white60)),
                Text(fmt.format(sunset),
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _SolarArcPainter extends CustomPainter {
  final double progress;
  final bool isDay;

  _SolarArcPainter({required this.progress, required this.isDay});

  @override
  void paint(Canvas canvas, Size size) {
    final baselineY = size.height - 12;
    final start = Offset(16, baselineY);
    final end = Offset(size.width - 16, baselineY);
    final ctrl = Offset(size.width / 2, -26);

    // Horizon line
    canvas.drawLine(
      Offset(0, baselineY),
      Offset(size.width, baselineY),
      Paint()
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.25),
    );

    // Dashed future arc
    final arcPath = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    canvas.drawPath(
      arcPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Colors.white.withValues(alpha: 0.24),
    );

    // Elapsed golden path
    final elapsedPath = Path();
    const samples = 40;
    final maxStep = (samples * progress).round();
    for (var i = 0; i <= maxStep; i++) {
      final t = i / samples;
      final pt = _quadBezier(start, ctrl, end, t);
      if (i == 0) {
        elapsedPath.moveTo(pt.dx, pt.dy);
      } else {
        elapsedPath.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(
      elapsedPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFCA28),
    );

    final sunPos = _quadBezier(start, ctrl, end, progress);
    if (isDay) {
      canvas.drawCircle(
        sunPos,
        14,
        Paint()..color = const Color(0xFFFFCA28).withValues(alpha: 0.32),
      );
      canvas.drawCircle(
        sunPos,
        7.5,
        Paint()..color = const Color(0xFFFFF59D),
      );
    } else {
      canvas.drawCircle(
        sunPos,
        6,
        Paint()..color = const Color(0xFF90CAF9),
      );
    }
  }

  Offset _quadBezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  bool shouldRepaint(covariant _SolarArcPainter old) =>
      old.progress != progress || old.isDay != isDay;
}

/// Animated liquid wave fill representing relative humidity.
class HumidityWaveGauge extends StatefulWidget {
  final int humidity;

  const HumidityWaveGauge({super.key, required this.humidity});

  @override
  State<HumidityWaveGauge> createState() => _HumidityWaveGaugeState();
}

class _HumidityWaveGaugeState extends State<HumidityWaveGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        return SizedBox(
          width: 78,
          height: 78,
          child: ClipOval(
            child: CustomPaint(
              painter: _WavePainter(
                level: (widget.humidity / 100.0).clamp(0.05, 0.98),
                phase: _ctrl.value * math.pi * 2,
              ),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.humidity}%',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  final double level;
  final double phase;

  _WavePainter({required this.level, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
    final baseY = size.height * (1 - level);
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 2) {
      final y = baseY + math.sin((x / size.width) * math.pi * 2 + phase) * 4.5;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.level != level || old.phase != phase;
}
