import 'package:flutter/material.dart';
import 'mood.dart';

class Bored extends Mood {
  const Bored() : super('bored', const Color(0xFF9AA5B1), words: 'bored|boring');

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..lineTo(34, 39);
}

const bored = Bored();
