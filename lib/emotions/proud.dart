import 'package:flutter/material.dart';
import 'mood.dart';

class Proud extends Mood {
  const Proud() : super('proud', const Color(0xFF5ED18A), words: 'proud|finished|did it|passed');

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..quadraticBezierTo(28, 44, 34, 36);
}

const proud = Proud();
