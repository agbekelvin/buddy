import 'package:flutter/material.dart';
import 'mood.dart';

class Shy extends Mood {
  const Shy() : super('shy', const Color(0xFFFFA8A8), words: 'shy|cute|beautiful');

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..quadraticBezierTo(28, 39, 34, 37);
}

const shy = Shy();
