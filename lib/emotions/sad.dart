import 'package:flutter/material.dart';
import 'mood.dart';

class Sad extends Mood {
  const Sad() : super('sad', const Color(0xFF7FB4F5), words: 'sad|sorry|tired|lonely|cry', speed: 1);

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..quadraticBezierTo(28, 33, 34, 37);
}

const sad = Sad();
