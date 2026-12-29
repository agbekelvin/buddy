import 'package:flutter/material.dart';
import 'brain.dart';
import 'store.dart';

class Session extends ChangeNotifier {
  Session(this.store) {
    chat = store.chats.isEmpty ? _blank() : store.chats.first;
  }
  final Store store;
  late Chat chat;
  bool busy = false;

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
    current.messages.add(Message(text, true));
    store.chats.remove(current);
    store.chats.insert(0, current);
    notifyListeners();
    var reply = offlineReply(text, store.todos);
    reply ??= store.apiKey.isEmpty
        ? 'Add your API key from the ☰ menu to chat with AI.'
        : await askAI(store.apiKey, current.messages);
    current.messages.add(Message(reply, false));
    await store.save();
    busy = false;
    notifyListeners();
  }
}
