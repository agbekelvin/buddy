import 'dart:math';
import 'package:flutter/material.dart';

const glow = Color(0xFF6FF5FF);

Paint stroke() => Paint()
  ..color = glow
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2.6
  ..strokeCap = StrokeCap.round;

/// Base emotion. Each file in this folder overrides only what makes it different.
class Mood {
  const Mood(this.name, this.color, {this.words = '', this.speed = 2});
  final String name;
  final Color color;
  final String words;
  final int speed;

  void eye(Canvas c, double x, double t) {
    c.drawOval(Rect.fromCenter(center: Offset(x, 25), width: 8.4, height: 11), Paint()..color = glow);
    c.drawCircle(Offset(x + 1.4, 23), 1.4, Paint()..color = Colors.white);
  }

  void brows(Canvas c) {}

  Path mouth() => Path()
    ..moveTo(22, 37)
    ..quadraticBezierTo(28, 42, 34, 37);

  double wave(double t) => sin(t * 2 * pi * speed);
}
