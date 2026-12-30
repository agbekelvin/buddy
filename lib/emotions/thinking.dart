import 'dart:math';
import 'package:flutter/material.dart';
import 'mood.dart';

class Thinking extends Mood {
  const Thinking() : super('thinking', const Color(0xFF4FC3B0));

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..lineTo(34, 37);

  @override
  void eye(Canvas c, double x, double t) => super.eye(c, x + sin(t * 4 * pi) * 2, t);
}

const thinking = Thinking();
