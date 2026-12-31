import 'package:flutter/material.dart';
import 'brain.dart';
import 'emotion.dart';
import 'store.dart';

class Session extends ChangeNotifier {
  Session(this.store) {
    memoryStore = store;
    activity.addListener(notifyListeners);
    chat = store.chats.isEmpty ? _blank() : store.chats.first;
  }
  final Store store;
  late Chat chat;
  bool busy = false;
  Message? fresh;
  String? draft;

  void stop() => stopAI();

  /// Removes the last question and its answer and returns the question.
  String? takeLast() {
    final list = chat.messages;
    final at = list.lastIndexWhere((m) => m.me);
    if (busy || at < 0) return null;
    final text = list[at].text;
    list.removeRange(at, list.length);
    return text;
  }

  void retry() {
    final text = takeLast();
    if (text != null) send(text);
  }

  void edit() {
    draft = takeLast();
    notifyListeners();
  }
  Mood mood = happy;
  DateTime lastActive = DateTime.now();

  @override
  void dispose() {
    activity.removeListener(notifyListeners);
    super.dispose();
  }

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
    runLog.clear();
    stopped = false;
    backedUp = false;
    activity.value = '⏳Thinking…';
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
    // Keep the code and terminal output above the answer.
    if (runLog.isNotEmpty && !reply.startsWith('⚠')) reply = '$runLog$reply';
    fresh = Message(reply, false);
    current.messages.add(fresh!);
    await store.save();
    busy = false;
    notifyListeners();
  }
}
