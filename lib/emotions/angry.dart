import 'package:flutter/material.dart';
import 'mood.dart';

class Angry extends Mood {
  const Angry() : super('angry', const Color(0xFFFF6B5E), words: 'angry|hate|annoyed', speed: 5);

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..quadraticBezierTo(28, 33, 34, 37);

  @override
  void brows(Canvas c) {
    c.drawLine(const Offset(15, 16), const Offset(24, 20), stroke());
    c.drawLine(const Offset(41, 16), const Offset(32, 20), stroke());
  }
}

const angry = Angry();
