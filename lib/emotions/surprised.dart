import 'package:flutter/material.dart';
import 'mood.dart';

class Surprised extends Mood {
  const Surprised() : super('surprised', const Color(0xFFB388FF), words: 'what|omg|really|whoa');

  @override
  Path mouth() => Path()..addOval(const Rect.fromLTRB(24, 34, 32, 42));
}

const surprised = Surprised();
