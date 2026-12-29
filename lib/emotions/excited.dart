import 'package:flutter/material.dart';
import 'mood.dart';

class Excited extends Mood {
  const Excited() : super('excited', const Color(0xFFFFC04D), words: 'wow|yay|great|awesome|won', speed: 6);

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..quadraticBezierTo(28, 46, 34, 37);

  @override
  void eye(Canvas c, double x, double t) {
    c.drawOval(Rect.fromCenter(center: Offset(x, 25), width: 10, height: 13), Paint()..color = glow);
    c.drawCircle(Offset(x + 1.6, 22), 1.8, Paint()..color = Colors.white);
  }
}

const excited = Excited();
