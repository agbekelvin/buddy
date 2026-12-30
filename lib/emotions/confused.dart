import 'package:flutter/material.dart';
import 'mood.dart';

class Confused extends Mood {
  const Confused() : super('confused', const Color(0xFFC9B458), words: 'confused|huh|no idea');

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..cubicTo(26, 33, 30, 41, 34, 37);
}

const confused = Confused();
