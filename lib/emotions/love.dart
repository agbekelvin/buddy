import 'package:flutter/material.dart';
import 'mood.dart';

class Love extends Mood {
  const Love() : super('love', const Color(0xFFFF7FB0), words: 'love|thank you|thanks', speed: 3);

  @override
  void eye(Canvas c, double x, double t) {
    final heart = Path()
      ..moveTo(x, 30)
      ..cubicTo(x - 9, 24, x - 5, 17, x, 22)
      ..cubicTo(x + 5, 17, x + 9, 24, x, 30);
    c.drawPath(heart, Paint()..color = const Color(0xFFFF5F9E));
  }
}

const love = Love();
