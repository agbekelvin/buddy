import 'package:flutter/material.dart';
import 'mood.dart';

class Scared extends Mood {
  const Scared() : super('scared', const Color(0xFF6C8CFF), words: 'scared|afraid|fear');

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..cubicTo(25, 33, 31, 41, 34, 37);
}

const scared = Scared();
