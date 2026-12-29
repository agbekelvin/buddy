import 'package:flutter/material.dart';
import 'brain.dart';
import 'store.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.store});
  final Store store;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  late Chat chat;
  bool busy = false;
  Offset buddy = const Offset(16, 16);

  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    chat = store.chats.isEmpty ? _blank() : store.chats.first;
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Chat _blank() => Chat(DateTime.now().millisecondsSinceEpoch, []);

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || busy) return;
    input.clear();
    final current = chat;
    setState(() {
      busy = true;
      current.messages.add(Message(text, true));
      store.chats.remove(current);
      store.chats.insert(0, current);
    });
    var reply = offlineReply(text, store.todos);
    if (reply == null) {
      reply = store.apiKey.isEmpty
          ? 'Add your API key with the key button to chat with AI.'
          : await askAI(store.apiKey, current.messages);
    }
    current.messages.add(Message(reply, false));
    await store.save();
    if (mounted) setState(() => busy = false);
  }

  Future<void> editKey() async {
    var value = store.apiKey;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Anthropic API key'),
        content: TextFormField(initialValue: value, obscureText: true, onChanged: (v) => value = v),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) await store.setApiKey(value);
  }

  Widget bubble(Message m, ColorScheme colors) {
    final text = SelectableText(m.text, style: const TextStyle(height: 1.35));
    if (!m.me) {
      return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: text);
    }
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 48, top: 4, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: colors.primaryContainer, borderRadius: BorderRadius.circular(16)),
        child: text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Buddy'), actions: [
        IconButton(tooltip: 'API key', onPressed: editKey, icon: const Icon(Icons.key)),
        IconButton(
            tooltip: 'New chat',
            onPressed: () => setState(() => chat = _blank()),
            icon: const Icon(Icons.add_comment_outlined)),
      ]),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(children: [
            const ListTile(title: Text('Chats')),
            for (final c in store.chats.take(20))
              ListTile(
                title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                selected: c.id == chat.id,
                onTap: () {
                  setState(() => chat = c);
                  Navigator.pop(context);
                },
              ),
          ]),
        ),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: LayoutBuilder(builder: (context, box) {
              final x = buddy.dx.clamp(0.0, box.maxWidth - 48);
              final y = buddy.dy.clamp(0.0, box.maxHeight > 48 ? box.maxHeight - 48 : 0.0);
              final list = [...chat.messages, if (busy) Message('Thinking…', false)];
              return Stack(children: [
                Positioned.fill(
                  child: ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    itemBuilder: (_, i) => bubble(list[list.length - 1 - i], colors),
                  ),
                ),
                Positioned(
                  right: x,
                  top: y,
                  child: GestureDetector(
                    onPanUpdate: (d) =>
                        setState(() => buddy = Offset(x - d.delta.dx, y + d.delta.dy)),
                    child: const CircleAvatar(
                        radius: 24, child: Text('🐣', style: TextStyle(fontSize: 26))),
                  ),
                ),
              ]);
            }),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  controller: input,
                  minLines: 1,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Message Buddy',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                ),
              ),
              IconButton(onPressed: busy ? null : send, icon: const Icon(Icons.send)),
            ]),
          ),
        ]),
      ),
    );
  }
}
