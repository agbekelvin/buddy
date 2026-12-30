import 'emotions/mood.dart';
import 'emotions/happy.dart';
import 'emotions/excited.dart';
import 'emotions/love.dart';
import 'emotions/sad.dart';
import 'emotions/angry.dart';
import 'emotions/thinking.dart';
import 'emotions/sleepy.dart';
import 'emotions/surprised.dart';
import 'emotions/shy.dart';
import 'emotions/proud.dart';
import 'emotions/confused.dart';
import 'emotions/laughing.dart';
import 'emotions/bored.dart';
import 'emotions/scared.dart';
export 'emotions/surprised.dart';
export 'emotions/shy.dart';
export 'emotions/proud.dart';
export 'emotions/confused.dart';
export 'emotions/laughing.dart';
export 'emotions/bored.dart';
export 'emotions/scared.dart';
export 'emotions/mood.dart';
export 'emotions/avatar.dart';
export 'emotions/happy.dart';
export 'emotions/excited.dart';
export 'emotions/love.dart';
export 'emotions/sad.dart';
export 'emotions/angry.dart';
export 'emotions/thinking.dart';
export 'emotions/sleepy.dart';

const List<Mood> moods = [happy, excited, love, sad, angry, thinking, sleepy, surprised, shy, proud, confused, laughing, bored, scared];

Mood guessMood(String text) {
  final t = text.toLowerCase();
  for (final m in moods) {
    if (m.words.isNotEmpty && RegExp('\\b(${m.words})\\b').hasMatch(t)) return m;
  }
  return happy;
}
