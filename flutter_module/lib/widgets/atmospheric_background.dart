import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/weather_models.dart';

/// Full-bleed live animated weather backdrop with physics-driven particles,
/// parallax clouds, volumetric sun rays, twinkling starfield, moon halo,
/// wind-tilted rain with splashes, branching lightning, and drifting snow.
class AtmosphericBackground extends StatefulWidget {
  final WeatherCondition condition;
  final bool isDay;
  final bool isGoldenHour;
  final double windSpeed; // km/h
  final Widget child;

  const AtmosphericBackground({
    super.key,
    required this.condition,
    required this.isDay,
    required this.isGoldenHour,
    required this.windSpeed,
    required this.child,
  });

  @override
  State<AtmosphericBackground> createState() => _AtmosphericBackgroundState();
}

class _AtmosphericBackgroundState extends State<AtmosphericBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _rainParticles;
  late final List<_SnowFlake> _snowFlakes;
  late final List<_Star> _stars;
  late final List<_CloudBlob> _clouds;
  late final List<_WindStreak> _windStreaks;

  double _time = 0;
  DateTime? _lastFrame;
  double _lightningAlpha = 0;
  double _nextLightningIn = 3.2;
  List<Offset> _lightningBolt = const [];
  final math.Random _rng = math.Random(42);

  @override
  void initState() {
    super.initState();
    _rainParticles = List.generate(130, (i) => _Particle.random(_rng, i));
    _snowFlakes = List.generate(95, (i) => _SnowFlake.random(_rng));
    _stars = List.generate(90, (i) => _Star.random(_rng));
    _clouds = List.generate(9, (i) => _CloudBlob.random(_rng, i));
    _windStreaks = List.generate(14, (i) => _WindStreak.random(_rng));

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..addListener(_onTick);
    _controller.repeat();
  }

  void _onTick() {
    final now = DateTime.now();
    final dt = _lastFrame == null
        ? 0.016
        : ((now.difference(_lastFrame!).inMicroseconds) / 1000000.0)
            .clamp(0.0, 0.05);
    _lastFrame = now;
    _time += dt;

    if (widget.condition == WeatherCondition.thunderstorm) {
      _nextLightningIn -= dt;
      if (_lightningAlpha > 0) {
        _lightningAlpha = math.max(0, _lightningAlpha - dt * 2.8);
      }
      if (_nextLightningIn <= 0) {
        _triggerLightning();
        _nextLightningIn = 2.4 + _rng.nextDouble() * 4.5;
      }
    } else if (_lightningAlpha > 0) {
      _lightningAlpha = 0;
    }
  }

  void _triggerLightning() {
    _lightningAlpha = 0.85 + _rng.nextDouble() * 0.15;
    final pts = <Offset>[];
    var x = 0.18 + _rng.nextDouble() * 0.64;
    var y = 0.0;
    pts.add(Offset(x, y));
    final steps = 8 + _rng.nextInt(4);
    for (var i = 1; i <= steps; i++) {
      x += (_rng.nextDouble() - 0.5) * 0.14;
      x = x.clamp(0.08, 0.92);
      y = (i / steps) * (0.48 + _rng.nextDouble() * 0.08);
      pts.add(Offset(x, y));
    }
    _lightningBolt = pts;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.condition.gradientFor(
      isDay: widget.isDay,
      isGoldenHour: widget.isGoldenHour,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
            ),
          ),
        ),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _AtmospherePainter(
                  time: _time,
                  condition: widget.condition,
                  isDay: widget.isDay,
                  isGoldenHour: widget.isGoldenHour,
                  windSpeed: widget.windSpeed,
                  rain: _rainParticles,
                  snow: _snowFlakes,
                  stars: _stars,
                  clouds: _clouds,
                  windStreaks: _windStreaks,
                  lightningAlpha: _lightningAlpha,
                  lightningBolt: _lightningBolt,
                ),
              );
            },
          ),
        ),
        // Soft bottom vignette for card legibility
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0.0, 0.45, 1.0],
              colors: [
                Color(0x22000000),
                Color(0x00000000),
                Color(0x55040A14),
              ],
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  final double time;
  final WeatherCondition condition;
  final bool isDay;
  final bool isGoldenHour;
  final double windSpeed;
  final List<_Particle> rain;
  final List<_SnowFlake> snow;
  final List<_Star> stars;
  final List<_CloudBlob> clouds;
  final List<_WindStreak> windStreaks;
  final double lightningAlpha;
  final List<Offset> lightningBolt;

  _AtmospherePainter({
    required this.time,
    required this.condition,
    required this.isDay,
    required this.isGoldenHour,
    required this.windSpeed,
    required this.rain,
    required this.snow,
    required this.stars,
    required this.clouds,
    required this.windStreaks,
    required this.lightningAlpha,
    required this.lightningBolt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final isNight = !isDay;

    // 1. Stars & shooting star at night for clear / partly cloudy
    if (isNight &&
        (condition == WeatherCondition.clear ||
            condition == WeatherCondition.partlyCloudy)) {
      _drawStars(canvas, size);
      _drawMoon(canvas, size);
    }

    // 2. Volumetric Sun & rays during daytime clear/partly cloudy/golden hour
    if (isDay &&
        (condition == WeatherCondition.clear ||
            condition == WeatherCondition.partlyCloudy ||
            isGoldenHour)) {
      _drawSun(canvas, size);
    }

    // 3. Drifting parallax clouds
    if (condition != WeatherCondition.clear) {
      _drawClouds(canvas, size);
    } else if (isDay) {
      _drawBokeh(canvas, size);
    }

    // 4. Fog atmospheric mist ribbons
    if (condition == WeatherCondition.fog) {
      _drawFog(canvas, size);
    }

    // 5. Brisk wind air ribbons
    if (windSpeed >= 12 ||
        condition == WeatherCondition.heavyRain ||
        condition == WeatherCondition.thunderstorm) {
      _drawWindStreaks(canvas, size);
    }

    // 6. Precipitation
    switch (condition) {
      case WeatherCondition.drizzle:
        _drawRain(canvas, size, count: 48, speedMult: 0.72, alphaMult: 0.45);
      case WeatherCondition.rain:
        _drawRain(canvas, size, count: 88, speedMult: 1.0, alphaMult: 0.65);
      case WeatherCondition.heavyRain:
        _drawRain(canvas, size, count: 130, speedMult: 1.35, alphaMult: 0.85);
      case WeatherCondition.thunderstorm:
        _drawRain(canvas, size, count: 130, speedMult: 1.45, alphaMult: 0.88);
        _drawLightning(canvas, size);
      case WeatherCondition.snow:
        _drawSnow(canvas, size);
      default:
        break;
    }
  }

  void _drawSun(Canvas canvas, Size size) {
    final center = Offset(
      size.width * 0.78,
      isGoldenHour ? size.height * 0.25 : size.height * 0.14,
    );
    final pulse = 1.0 + math.sin(time * 1.1) * 0.05;
    final coreColor =
        isGoldenHour ? const Color(0xFFFFCA28) : const Color(0xFFFFF59D);
    final glowColor =
        isGoldenHour ? const Color(0xFFFF7043) : const Color(0xFFFFB74D);

    // Outer ambient bloom
    final bloomPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          coreColor.withValues(alpha: 0.55),
          glowColor.withValues(alpha: 0.24),
          glowColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.35, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.62 * pulse));
    canvas.drawCircle(center, size.width * 0.62 * pulse, bloomPaint);

    // Rotating volumetric rays
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(time * 0.055);
    const rayCount = 12;
    for (var i = 0; i < rayCount; i++) {
      final angle = (i / rayCount) * math.pi * 2;
      final rayLen = size.width * (i.isEven ? 0.56 : 0.42);
      final rayWidth = i.isEven ? 0.14 : 0.09;
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(
          math.cos(angle - rayWidth) * rayLen,
          math.sin(angle - rayWidth) * rayLen,
        )
        ..lineTo(
          math.cos(angle + rayWidth) * rayLen,
          math.sin(angle + rayWidth) * rayLen,
        )
        ..close();
      final rayPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: i.isEven ? 0.14 : 0.08),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: rayLen));
      canvas.drawPath(path, rayPaint);
    }
    canvas.restore();

    // Sun disc
    final discPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white, coreColor, glowColor.withValues(alpha: 0.0)],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: 52 * pulse));
    canvas.drawCircle(center, 52 * pulse, discPaint);
  }

  void _drawBokeh(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 8; i++) {
      final progress = (time * 0.015 + i * 0.17) % 1.0;
      final x = size.width * (0.1 + (i * 0.12 + math.sin(time * 0.3 + i) * 0.03));
      final y = size.height * (0.05 + progress * 0.65);
      final r = 10.0 + (i % 4) * 9.0;
      paint.color = Colors.white.withValues(
        alpha: 0.045 * math.sin(progress * math.pi),
      );
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  void _drawStars(Canvas canvas, Size size) {
    final starPaint = Paint();
    for (final s in stars) {
      final twinkle = 0.45 + 0.55 * math.sin(time * s.speed + s.phase);
      starPaint.color = Colors.white.withValues(alpha: s.alpha * twinkle);
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height * 0.62),
        s.radius * (0.85 + twinkle * 0.25),
        starPaint,
      );
    }

    // Periodic shooting star
    final shootCycle = time % 9.5;
    if (shootCycle < 1.1) {
      final p = shootCycle / 1.1;
      final start = Offset(size.width * 0.12 + p * size.width * 0.55, size.height * 0.07 + p * size.height * 0.18);
      final tail = Offset(start.dx - 70 * (1 - p * 0.3), start.dy - 24 * (1 - p * 0.3));
      final alpha = math.sin(p * math.pi) * 0.85;
      final paint = Paint()
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromPoints(tail, start));
      canvas.drawLine(tail, start, paint);
    }
  }

  void _drawMoon(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.77, size.height * 0.14);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFDCEBFF).withValues(alpha: 0.36),
          const Color(0xFF90CAF9).withValues(alpha: 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: 115));
    canvas.drawCircle(center, 115, haloPaint);

    // Moon body
    canvas.save();
    final moonPath = Path()..addOval(Rect.fromCircle(center: center, radius: 28));
    final cutoutPath = Path()
      ..addOval(Rect.fromCircle(center: center.translate(10, -7), radius: 24));
    final crescent = Path.combine(PathOperation.difference, moonPath, cutoutPath);
    canvas.drawPath(
      crescent,
      Paint()
        ..color = const Color(0xFFF1F5F9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2),
    );
    canvas.restore();
  }

  void _drawClouds(Canvas canvas, Size size) {
    final isStorm = condition == WeatherCondition.thunderstorm ||
        condition == WeatherCondition.heavyRain;
    final opacityBase = switch (condition) {
      WeatherCondition.partlyCloudy => isDay ? 0.24 : 0.14,
      WeatherCondition.fog => 0.22,
      WeatherCondition.thunderstorm => 0.32,
      _ => isDay ? 0.20 : 0.16,
    };
    final tint = isStorm
        ? const Color(0xFF1E293B)
        : (isDay ? Colors.white : const Color(0xFF94A3B8));

    for (final c in clouds) {
      final speedScale = 0.008 + (windSpeed.clamp(0, 60) / 60.0) * 0.02;
      final cx = (((c.x + time * speedScale * c.speed) % 1.55) - 0.28) * size.width;
      final cy = c.y * size.height * 0.48;
      final w = c.width * size.width;
      final h = c.height * size.height * 0.14;

      final paint = Paint()
        ..color = tint.withValues(alpha: opacityBase * c.opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);

      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h), paint);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - w * 0.22, cy + h * 0.1),
          width: w * 0.65,
          height: h * 0.85,
        ),
        paint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + w * 0.24, cy + h * 0.12),
          width: w * 0.58,
          height: h * 0.8,
        ),
        paint,
      );
    }
  }

  void _drawFog(Canvas canvas, Size size) {
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.18 + i * 0.2);
      final drift = math.sin(time * (0.2 + i * 0.05) + i) * size.width * 0.08;
      final rect = Rect.fromCenter(
        center: Offset(size.width / 2 + drift, y),
        width: size.width * 1.4,
        height: 110,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.0),
              Colors.white.withValues(alpha: 0.11),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(rect),
      );
    }
  }

  void _drawWindStreaks(Canvas canvas, Size size) {
    final intensity = (windSpeed / 45.0).clamp(0.18, 0.85);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    for (final ws in windStreaks) {
      final speed = 0.22 + ws.speed * (0.45 + intensity);
      final progress = (ws.phase + time * speed) % 1.4;
      final startX = (progress - 0.2) * size.width;
      final y = ws.y * size.height;
      final len = 60 + ws.length * 90 * intensity;
      final alpha = math.sin((progress / 1.4).clamp(0.0, 1.0) * math.pi) *
          0.16 *
          intensity;

      paint.color = Colors.white.withValues(alpha: alpha);
      final path = Path()
        ..moveTo(startX, y)
        ..quadraticBezierTo(
          startX + len * 0.5,
          y + math.sin(time * 2 + ws.phase * 6) * 8,
          startX + len,
          y,
        );
      canvas.drawPath(path, paint);
    }
  }

  void _drawRain(
    Canvas canvas,
    Size size, {
    required int count,
    required double speedMult,
    required double alphaMult,
  }) {
    final slant = (0.08 + (windSpeed / 60.0).clamp(0.0, 0.32));
    final paint = Paint()..strokeCap = StrokeCap.round;
    final splashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var i = 0; i < math.min(count, rain.length); i++) {
      final p = rain[i];
      final v = p.speed * speedMult;
      final progress = (p.y + time * v) % 1.15;
      final x = ((p.x + progress * slant * 0.9) % 1.15 - 0.08) * size.width;
      final y = (progress - 0.08) * size.height;
      final len = p.length * (0.8 + speedMult * 0.35);

      paint
        ..strokeWidth = p.depth * 1.65
        ..color = const Color(0xFFD6EEFF)
            .withValues(alpha: p.alpha * alphaMult);
      canvas.drawLine(
        Offset(x, y),
        Offset(x + len * slant, y + len),
        paint,
      );

      // Subtle splash ripples near bottom for foreground drops
      if (p.depth > 0.78 && progress > 0.96 && progress < 1.06) {
        final sp = (progress - 0.96) / 0.10;
        splashPaint.color =
            Colors.white.withValues(alpha: (1 - sp) * 0.28 * alphaMult);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, size.height * 0.96 - (i % 5) * 14),
            width: 8 + sp * 16,
            height: 2 + sp * 4,
          ),
          splashPaint,
        );
      }
    }
  }

  void _drawSnow(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final windDrift = (windSpeed / 50.0).clamp(0.0, 0.35);

    for (final s in snow) {
      final progress = (s.y + time * s.speed) % 1.1;
      final sway = math.sin(time * s.swaySpeed + s.phase) * 18;
      final x = ((s.x + progress * windDrift) % 1.1) * size.width + sway;
      final y = (progress - 0.05) * size.height;

      paint.color = Colors.white.withValues(alpha: s.alpha);
      if (s.radius > 2.6) {
        paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      } else {
        paint.maskFilter = null;
      }
      canvas.drawCircle(Offset(x, y), s.radius, paint);
    }
  }

  void _drawLightning(Canvas canvas, Size size) {
    if (lightningAlpha <= 0.01) return;

    // Sky flash
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color =
            const Color(0xFFE0E7FF).withValues(alpha: lightningAlpha * 0.28),
    );

    if (lightningBolt.length < 2) return;
    final path = Path()
      ..moveTo(lightningBolt.first.dx * size.width, lightningBolt.first.dy * size.height);
    for (var i = 1; i < lightningBolt.length; i++) {
      path.lineTo(
        lightningBolt[i].dx * size.width,
        lightningBolt[i].dy * size.height,
      );
    }

    // Outer glow
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFB388FF).withValues(alpha: lightningAlpha * 0.65)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    // Bright core
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: lightningAlpha),
    );
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) => true;
}

class _Particle {
  final double x;
  final double y;
  final double speed;
  final double length;
  final double depth;
  final double alpha;

  _Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.length,
    required this.depth,
    required this.alpha,
  });

  factory _Particle.random(math.Random rng, int i) {
    final depth = 0.35 + rng.nextDouble() * 0.65;
    return _Particle(
      x: rng.nextDouble() * 1.15,
      y: rng.nextDouble() * 1.15,
      speed: 0.75 + depth * 1.25,
      length: 12 + depth * 20,
      depth: depth,
      alpha: 0.22 + depth * 0.45,
    );
  }
}

class _SnowFlake {
  final double x;
  final double y;
  final double speed;
  final double radius;
  final double swaySpeed;
  final double phase;
  final double alpha;

  _SnowFlake({
    required this.x,
    required this.y,
    required this.speed,
    required this.radius,
    required this.swaySpeed,
    required this.phase,
    required this.alpha,
  });

  factory _SnowFlake.random(math.Random rng) => _SnowFlake(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        speed: 0.05 + rng.nextDouble() * 0.11,
        radius: 1.4 + rng.nextDouble() * 3.0,
        swaySpeed: 0.7 + rng.nextDouble() * 1.5,
        phase: rng.nextDouble() * math.pi * 2,
        alpha: 0.35 + rng.nextDouble() * 0.55,
      );
}

class _Star {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;
  final double alpha;

  _Star({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
    required this.alpha,
  });

  factory _Star.random(math.Random rng) => _Star(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 0.6 + rng.nextDouble() * 1.6,
        speed: 1.0 + rng.nextDouble() * 3.0,
        phase: rng.nextDouble() * math.pi * 2,
        alpha: 0.4 + rng.nextDouble() * 0.6,
      );
}

class _CloudBlob {
  final double x;
  final double y;
  final double width;
  final double height;
  final double speed;
  final double opacity;

  _CloudBlob({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.speed,
    required this.opacity,
  });

  factory _CloudBlob.random(math.Random rng, int i) => _CloudBlob(
        x: rng.nextDouble() * 1.5,
        y: 0.06 + (i / 9.0) * 0.75 + rng.nextDouble() * 0.08,
        width: 0.48 + rng.nextDouble() * 0.45,
        height: 0.72 + rng.nextDouble() * 0.48,
        speed: 0.6 + rng.nextDouble() * 0.9,
        opacity: 0.55 + rng.nextDouble() * 0.45,
      );
}

class _WindStreak {
  final double y;
  final double phase;
  final double speed;
  final double length;

  _WindStreak({
    required this.y,
    required this.phase,
    required this.speed,
    required this.length,
  });

  factory _WindStreak.random(math.Random rng) => _WindStreak(
        y: 0.08 + rng.nextDouble() * 0.84,
        phase: rng.nextDouble() * 1.4,
        speed: 0.4 + rng.nextDouble() * 0.8,
        length: 0.5 + rng.nextDouble() * 0.9,
      );
}
