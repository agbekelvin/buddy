import 'package:flutter/material.dart';
import 'mood.dart';

class Sleepy extends Mood {
  const Sleepy() : super('sleepy', const Color(0xFFA7AACB), speed: 1);

  @override
  void eye(Canvas c, double x, double t) => c.drawLine(Offset(x - 4, 26), Offset(x + 4, 26), stroke());
}

const sleepy = Sleepy();
