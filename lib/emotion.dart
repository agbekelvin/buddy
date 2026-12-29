import 'emotions/mood.dart';
import 'emotions/happy.dart';
import 'emotions/excited.dart';
import 'emotions/love.dart';
import 'emotions/sad.dart';
import 'emotions/angry.dart';
import 'emotions/thinking.dart';
import 'emotions/sleepy.dart';
export 'emotions/mood.dart';
export 'emotions/avatar.dart';
export 'emotions/happy.dart';
export 'emotions/excited.dart';
export 'emotions/love.dart';
export 'emotions/sad.dart';
export 'emotions/angry.dart';
export 'emotions/thinking.dart';
export 'emotions/sleepy.dart';

const List<Mood> moods = [happy, excited, love, sad, angry, thinking, sleepy];

Mood guessMood(String text) {
  final t = text.toLowerCase();
  for (final m in moods) {
    if (m.words.isNotEmpty && RegExp('\\b(${m.words})\\b').hasMatch(t)) return m;
  }
  return happy;
}
