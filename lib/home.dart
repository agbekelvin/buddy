import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'emotion.dart';

/// Frosted, see-through surface.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = 32});
  final Widget child;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
                color: Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: Colors.white24, width: 0.5)),
            child: child,
          ),
        ),
      );
}

class Orb extends StatefulWidget {
  const Orb({super.key, required this.mood, this.active = false, this.wave = false});
  final Mood mood;
  final bool active;
  final bool wave;
  @override
  State<Orb> createState() => _OrbState();
}

class _OrbState extends State<Orb> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: clock,
        builder: (_, __) => CustomPaint(
            size: Size.infinite,
            painter: widget.wave
                ? _Wave(clock.value, widget.active)
                : _Ring(clock.value, widget.mood == happy ? const Color(0xFF7C8CFF) : widget.mood.color, widget.active)),
      );
}

class _Ring extends CustomPainter {
  _Ring(this.t, this.tint, this.active);
  final double t;
  final Color tint;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final r = min(size.width, size.height) * 0.4;
    final shader = SweepGradient(colors: [
      const Color(0xFFFFB24D), const Color(0xFFFF5FC8), const Color(0xFFB06CFF),
      const Color(0xFF4DE8FF), tint, const Color(0xFFFF5FC8), const Color(0xFFFFB24D),
    ], transform: GradientRotation(sin(t * 2 * pi) * 0.5))
        .createShader(Rect.fromCircle(center: centre, radius: r));
    void strand(int k, double width, double blur) {
      final path = Path();
      for (var i = 0; i <= 120; i++) {
        final a = i / 120 * 2 * pi;
        final wobble = sin(a * (5 + k % 4) + t * 2 * pi * (active ? 6 : 2) * (k.isEven ? 1 : -1) + k * 1.3) * r * (active ? 0.08 : 0.045);
        final p = centre + Offset(cos(a), sin(a)) * (r + wobble);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      final paint = Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..blendMode = BlendMode.plus;
      if (blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      canvas.drawPath(path..close(), paint);
    }

    strand(0, r * 0.16, r * 0.1);
    strand(1, r * 0.06, 4);
    for (var k = 2; k < 14; k++) {
      strand(k, 1.2, 0);
    }
    // Faint line across the middle.
    for (final side in [1.0, -1.0]) {
      final line = Path()..moveTo(centre.dx - r * 0.65, centre.dy);
      line.cubicTo(centre.dx - r * 0.3, centre.dy - 10 * side, centre.dx + r * 0.3, centre.dy + 10 * side, centre.dx + r * 0.65, centre.dy);
      canvas.drawPath(line, Paint()..color = Colors.white24..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(_Ring old) => true;
}

class _Wave extends CustomPainter {
  _Wave(this.t, this.active);
  final double t;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final shader = const LinearGradient(colors: [Color(0x004DE8FF), Color(0xFF4DE8FF), Color(0xFFB06CFF), Color(0x00B06CFF)])
        .createShader(Offset.zero & size);
    for (var k = 0; k < 6; k++) {
      final path = Path();
      for (var x = 0.0; x <= size.width; x += 4) {
        final envelope = pow(sin(pi * x / size.width), 3);
        final y = size.height / 2 +
            sin(x / size.width * pi * (4 + k % 3) + t * 2 * pi * (active ? 8 : 3) + k) * envelope * size.height * (active ? 0.45 : 0.22);
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, Paint()..shader = shader..style = PaintingStyle.stroke..strokeWidth = 1.2);
    }
  }

  @override
  bool shouldRepaint(_Wave old) => true;
}
