import 'package:flutter/material.dart';
import 'mood.dart';

class Laughing extends Mood {
  const Laughing() : super('laughing', const Color(0xFFFF9F45), words: 'haha|lol|funny|joke');

  @override
  Path mouth() => Path()
    ..moveTo(22, 37)
    ..cubicTo(22, 48, 34, 48, 34, 37);
}

const laughing = Laughing();
