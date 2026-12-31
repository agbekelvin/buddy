import 'dart:convert';
import 'dart:ui';
import 'emotion.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Message {
  Message(this.text, this.me);
  final String text;
  final bool me;
  Map<String, dynamic> toJson() => {'t': text, 'me': me};
  static Message fromJson(Map<String, dynamic> j) => Message(j['t'] as String, j['me'] as bool);
}

class Chat {
  Chat(this.id, this.messages);
  final int id;
  final List<Message> messages;

  String get title {
    if (messages.isEmpty) return 'New chat';
    final first = messages.firstWhere((m) => m.me, orElse: () => messages.first).text;
    return first.length > 32 ? '${first.substring(0, 32)}…' : first;
  }

  Map<String, dynamic> toJson() => {'id': id, 'm': messages.map((m) => m.toJson()).toList()};
  static Chat fromJson(Map<String, dynamic> j) => Chat(
      j['id'] as int,
      (j['m'] as List).map((m) => Message.fromJson(m as Map<String, dynamic>)).toList());
}

class Store {
  Store(this.prefs, this.chats, this.todos);
  final SharedPreferences prefs;
  final List<Chat> chats;
  final List<String> todos;

  static Future<Store> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('chats');
    final chats = raw == null
        ? <Chat>[]
        : (jsonDecode(raw) as List).map((c) => Chat.fromJson(c as Map<String, dynamic>)).toList();
    return Store(p, chats, p.getStringList('todos') ?? <String>[]);
  }

  String get name => prefs.getString('name') ?? '';
  Future<void> setName(String v) => prefs.setString('name', v.trim());

  List<String> get memory => prefs.getStringList('memory') ?? const [];
  String get botName => prefs.getString('bot') ?? 'Buddy';
  bool get cat => prefs.getBool('cat') ?? false;
  Color get tint => moods[prefs.getInt('tint') ?? 0].color;

  bool get useGroq => prefs.getBool('useGroq') ?? false;
  String get claudeKey => prefs.getString('key') ?? '';
  String get groqKey => prefs.getString('groqKey') ?? '';
  String get apiKey => useGroq ? groqKey : claudeKey;
  Future<void> setApiKey(String v) => prefs.setString('key', v.trim());

  Future<void> save() async {
    await prefs.setString('chats', jsonEncode(chats.take(20).map((c) => c.toJson()).toList()));
    await prefs.setStringList('todos', todos);
  }
}
