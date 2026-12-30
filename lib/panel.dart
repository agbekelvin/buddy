import 'package:flutter/material.dart';
import 'screens.dart';
import 'session.dart';
import 'store.dart';
import 'widgets.dart';

class ChatPanel extends StatefulWidget {
  const ChatPanel({super.key, required this.session, required this.close});
  final Session session;
  final VoidCallback close;
  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  bool tasks = false;
  bool history = false;
  Session get session => widget.session;

  Future<void> menu(String v) async {
    if (v == 'new') {
      session.open();
      setState(() => tasks = history = false);
    } else if (v == 'list') {
      setState(() {
        history = true;
        tasks = false;
      });
    } else if (v == 'key') {
      var key = session.store.apiKey;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Anthropic API key'),
          content: TextFormField(initialValue: key, obscureText: true, onChanged: (t) => key = t),
          actions: [TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save'))],
        ),
      );
      if (ok == true) await session.store.setApiKey(key);
    } else {
      await overlay.invokeMethod(v);
    }
  }

  Widget body() {
    if (history) {
      return ListView(children: [
        for (final Chat c in session.store.chats.take(20))
          ListTile(
            title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () {
              session.open(c);
              setState(() => history = false);
            },
          ),
      ]);
    }
    if (tasks) {
      final todos = session.store.todos;
      if (todos.isEmpty) return const Center(child: Text('Say “add buy milk” in chat.'));
      return ListView(children: [
        for (var i = 0; i < todos.length; i++)
          CheckboxListTile(
            value: false,
            title: Text(todos[i]),
            onChanged: (_) async {
              setState(() => todos.removeAt(i));
              await session.store.save();
            },
          ),
      ]);
    }
    final list = [...session.chat.messages, if (session.busy) Message('Thinking…', false)];
    return ListView.builder(
      reverse: true,
      itemCount: list.length,
      itemBuilder: (_, i) => Bubble(list[list.length - 1 - i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    const items = {
      'new': 'New chat',
      'list': 'Chat list',
      'start': 'Turn on bubble',
      'stop': 'Turn off bubble',
      'screen_settings': 'Screen reading',
      'storage': 'Allow music files',
      'key': 'API key',
    };
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      elevation: 12,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.menu),
              onSelected: menu,
              itemBuilder: (_) =>
                  [for (final e in items.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
            ),
            Expanded(
              child: Center(
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text('Chat')),
                    ButtonSegment(value: true, label: Text('Tasks')),
                  ],
                  selected: {tasks},
                  onSelectionChanged: (s) => setState(() {
                    tasks = s.first;
                    history = false;
                  }),
                ),
              ),
            ),
            IconButton(onPressed: widget.close, icon: const Icon(Icons.close)),
          ]),
          Expanded(child: ListenableBuilder(listenable: session, builder: (_, __) => body())),
          const SizedBox(height: 6),
          if (!tasks && !history) InputBar(session: session),
        ]),
      ),
    );
  }
}
