import 'dart:math';
import 'package:flutter/material.dart';
import '../emotion.dart';

class Avatar extends StatefulWidget {
  const Avatar({super.key, required this.mood, this.size = 180, this.music = false, this.cat = false, this.tint});
  final Mood mood;
  final double size;
  final bool music;
  final bool cat;
  final Color? tint;
  @override
  State<Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<Avatar> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.mood == happy ? widget.tint ?? widget.mood.color : widget.mood.color;
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: base),
      duration: const Duration(milliseconds: 500),
      builder: (_, color, __) => AnimatedBuilder(
        animation: clock,
        builder: (_, __) {
          final beat = widget.music ? sin(clock.value * 16 * pi) : widget.mood.wave(clock.value);
          // While music plays it takes turns: nod, sway, bounce.
          final dance = widget.music ? (clock.value * 3).floor() % 3 : -1;
          final step = sin(clock.value * 16 * pi);
          final size = widget.size;
          return Transform.translate(
            offset: Offset(dance == 1 ? step * size * 0.06 : 0,
                dance == 2 ? -step.abs() * size * 0.09 : beat * size * 0.025),
            child: Transform.rotate(
              angle: dance == 1 ? step * 0.14 : 0,
              alignment: Alignment.bottomCenter,
              child: CustomPaint(
                size: Size.square(size),
                painter: _Face(widget.mood, color ?? base, clock.value, widget.music, widget.cat),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Face extends CustomPainter {
  _Face(this.mood, this.color, this.t, this.music, this.cat);
  final Mood mood;
  final Color color;
  final double t;
  final bool music, cat;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 66);
    c.translate(5, 11);
    final fill = Paint()..color = color;
    if (cat) {
      for (final x in [8.0, 48.0]) {
        c.drawPath(Path()..moveTo(x - 7, 16)..lineTo(x, -8)..lineTo(x + 9, 10)..close(), fill);
      }
    } else {
      c.drawLine(const Offset(28, 3), const Offset(28, -5), Paint()..color = color..strokeWidth = 3);
      c.drawCircle(const Offset(28, -6), 3 + sin(t * 2 * pi * 3).abs(), Paint()..color = glow);
    }
    const centre = Offset(28, 28);
    c.drawCircle(centre, 27, fill);
    c.drawCircle(centre, 27, Paint()
      ..shader = const RadialGradient(center: Alignment(-0.4, -0.5), colors: [Color(0x99FFFFFF), Color(0x00FFFFFF), Color(0x40000000)], stops: [0, 0.6, 1])
          .createShader(Rect.fromCircle(center: centre, radius: 27)));
    final nod = music && (t * 3).floor() % 3 == 0 ? sin(t * 16 * pi).abs() * 6 : 0.0;
    c.save();
    c.translate(0, nod);
    c.drawRRect(RRect.fromLTRBR(8, 13, 48, 44, const Radius.circular(15)), Paint()..color = const Color(0xFF12142E));

    final blink = t > 0.95;
    for (final x in [20.0, 36.0]) {
      if (blink) {
        c.drawLine(Offset(x - 4, 26), Offset(x + 4, 26), stroke());
      } else {
        mood.eye(c, x, t);
      }
    }
    mood.brows(c);
    c.drawPath(mood.mouth(), stroke());
    for (final x in [14.0, 42.0]) {
      c.drawOval(Rect.fromCenter(center: Offset(x, 34), width: 7, height: 4), Paint()..color = const Color(0x88FF7FB0));
    }
    c.restore();
    if (music) {
      // Notes float up and out of both headphones.
      for (var i = 0; i < 4; i++) {
        final life = (t * 4 + i * 0.25) % 1;
        final side = i.isEven ? -1.0 : 1.0;
        final note = TextPainter(
          text: TextSpan(
              text: i < 2 ? '♪' : '♫',
              style: TextStyle(fontSize: 11, color: glow.withAlpha(((1 - life) * 255).round()))),
          textDirection: TextDirection.ltr,
        )..layout();
        note.paint(c, Offset(28 + side * (26 + life * 14) - 4 + sin(life * 2 * pi) * 3, 20 - life * 30));
      }
      c.drawArc(const Rect.fromLTRB(1, -2, 55, 50), pi, pi, false, Paint()..color = const Color(0xFF2B2E55)..style = PaintingStyle.stroke..strokeWidth = 5);
      for (final x in [-3.0, 49.0]) {
        c.drawRRect(RRect.fromLTRBR(x, 22, x + 10, 40, const Radius.circular(5)), Paint()..color = const Color(0xFFFF5FA2));
      }
    }
  }

  @override
  bool shouldRepaint(_Face old) => true;
}
