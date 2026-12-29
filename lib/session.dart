import 'package:flutter/material.dart';
import 'brain.dart';
import 'emotion.dart';
import 'store.dart';

class Session extends ChangeNotifier {
  Session(this.store) {
    chat = store.chats.isEmpty ? _blank() : store.chats.first;
  }
  final Store store;
  late Chat chat;
  bool busy = false;
  Mood mood = happy;
  DateTime lastActive = DateTime.now();

  void feel(Mood m) {
    if (m != sleepy) lastActive = DateTime.now();
    if (m == mood) return;
    mood = m;
    notifyListeners();
  }

  Chat _blank() => Chat(DateTime.now().millisecondsSinceEpoch, []);

  void open([Chat? c]) {
    chat = c ?? _blank();
    notifyListeners();
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || busy) return;
    final current = chat;
    busy = true;
    lastActive = DateTime.now();
    mood = thinking;
    current.messages.add(Message(text, true));
    store.chats.remove(current);
    store.chats.insert(0, current);
    notifyListeners();
    var reply = offlineReply(text, store.todos);
    reply ??= store.apiKey.isEmpty
        ? 'Add your API key in Settings to chat with AI.'
        : await askAI(store.apiKey, current.messages);
    mood = guessMood(text);
    final tag = RegExp(r'^\s*\[(\w+)\]\s*').firstMatch(reply);
    if (tag != null) {
      for (final m in moods) {
        if (m.name == tag.group(1)) mood = m;
      }
      reply = reply.substring(tag.end);
    }
    lastActive = DateTime.now();
    current.messages.add(Message(reply, false));
    await store.save();
    busy = false;
    notifyListeners();
  }
}
