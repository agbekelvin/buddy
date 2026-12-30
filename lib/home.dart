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
  const Orb({super.key, required this.mood, required this.child, this.active = false});
  final Mood mood;
  final Widget child;
  final bool active;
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
        builder: (_, child) => CustomPaint(painter: _Rings(clock.value, widget.mood.color, widget.active), child: child),
        child: Center(child: widget.child),
      );
}

class _Rings extends CustomPainter {
  _Rings(this.t, this.tint, this.active);
  final double t;
  final Color tint;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final r = min(size.width, size.height) * 0.38;
    final colors = [tint, const Color(0xFF4DE8FF), const Color(0xFFB06CFF), const Color(0xFFFF5FC8), const Color(0xFFFFB24D), tint];
    final shader = SweepGradient(colors: colors, transform: GradientRotation(t * 2 * pi))
        .createShader(Rect.fromCircle(center: centre, radius: r));
    for (var k = 0; k < 7; k++) {
      final path = Path();
      for (var i = 0; i <= 90; i++) {
        final a = i / 90 * 2 * pi;
        final wobble = sin(a * (3 + k % 3) + t * 2 * pi * (active ? 6 : 2) + k) * (active ? 9 : 4);
        final p = centre + Offset(cos(a), sin(a)) * (r + wobble);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      final paint = Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = k == 0 ? 10 : 1.4;
      if (k == 0) paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawPath(path..close(), paint);
    }
  }

  @override
  bool shouldRepaint(_Rings old) => true;
}
