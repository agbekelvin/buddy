import 'dart:convert';
import 'package:http/http.dart' as http;
import 'store.dart';

/// Simple commands that work without the internet. Returns null for anything else.
String? offlineReply(String text, List<String> todos) {
  final t = text.trim();
  final low = t.toLowerCase();
  if (low.startsWith('add ') && !t.contains('\n') && t.length < 80) {
    todos.add(t.substring(4));
    return 'Added: ${t.substring(4)}';
  }
  if (low.startsWith('done ')) {
    final n = int.tryParse(low.substring(5));
    if (n != null && n > 0 && n <= todos.length) return 'Done: ${todos.removeAt(n - 1)}';
  }
  if (low == 'list' || low == 'my list') {
    if (todos.isEmpty) return 'Your list is empty. Say “add buy milk”.';
    return [for (var i = 0; i < todos.length; i++) '${i + 1}. ${todos[i]}'].join('\n');
  }
  if (low == 'time') return DateTime.now().toString().substring(0, 16);
  return null;
}

Future<String> askAI(String key, List<Message> history) async {
  var recent = history.length > 10 ? history.sublist(history.length - 10) : history;
  recent = recent.skipWhile((m) => !m.me).toList();
  try {
    final res = await http
        .post(
          Uri.parse('https://api.anthropic.com/v1/messages'),
          headers: {
            'content-type': 'application/json',
            'x-api-key': key,
            'anthropic-version': '2023-06-01',
          },
          body: jsonEncode({
            'model': 'claude-haiku-5-5',
            'max_tokens': 4096,
            'system': 'You are Buddy, a friendly, concise helper.',
            'messages': [
              for (final m in recent) {'role': m.me ? 'user' : 'assistant', 'content': m.text}
            ],
          }),
        )
        .timeout(const Duration(seconds: 90));
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      return 'AI error ${res.statusCode}: ${body['error']?['message'] ?? 'unknown'}';
    }
    return (body['content'] as List)
        .where((b) => b['type'] == 'text')
        .map((b) => b['text'] as String)
        .join();
  } catch (e) {
    return 'I could not reach the AI. Check your internet and try again.';
  }
}
