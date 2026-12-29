import 'dart:async';
import 'package:flutter/material.dart';
import 'emotion.dart';
import 'screens.dart';
import 'session.dart';
import 'settings.dart';
import 'store.dart';
import 'widgets.dart';

class Home extends StatefulWidget {
  const Home({super.key, required this.store});
  final Store store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late final session = Session(widget.store);
  late final Timer ticker;
  int tab = 0, focusLeft = 0, seconds = 0;
  bool music = false;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (++seconds % 3 == 0) {
        final playing = await overlay.invokeMethod('music_status') == 'Audio is playing.';
        if (!mounted) return;
        if (playing != music) setState(() => music = playing);
        if (!session.busy && DateTime.now().difference(session.lastActive).inSeconds > 60) {
          session.feel(sleepy);
        }
      }
      if (focusLeft > 0) {
        setState(() => focusLeft--);
        if (focusLeft == 0) session.feel(excited);
      }
    });
  }

  @override
  void dispose() {
    ticker.cancel();
    session.dispose();
    super.dispose();
  }

  Widget buddy() {
    final s = widget.store;
    final last = session.chat.messages.isEmpty ? null : session.chat.messages.last;
    return Column(children: [
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            child: Column(children: [
              GestureDetector(
                onTap: () => session.feel(excited),
                onDoubleTap: () => session.feel(love),
                child: Avatar(mood: session.mood, music: music, cat: s.cat, tint: s.tint),
              ),
              const SizedBox(height: 24),
              Text(s.botName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                    session.busy ? 'Thinking…' : last == null || last.me ? 'Hey ${s.name}! What’s new?' : last.text,
                    textAlign: TextAlign.center, maxLines: 8, overflow: TextOverflow.ellipsis),
              ),
            ]),
          ),
        ),
      ),
      InputBar(session: session),
    ]);
  }

  Widget chat() {
    final list = [...session.chat.messages, if (session.busy) Message('Thinking…', false)];
    return Column(children: [
      Row(children: [
        Avatar(mood: session.mood, size: 44, cat: widget.store.cat, tint: widget.store.tint, music: music),
        const Spacer(),
        PopupMenuButton<Chat>(
          icon: const Icon(Icons.history),
          onSelected: session.open,
          itemBuilder: (_) => [for (final c in widget.store.chats.take(20)) PopupMenuItem(value: c, child: Text(c.title))],
        ),
        IconButton(onPressed: () => session.open(), icon: const Icon(Icons.add_comment_outlined)),
      ]),
      Expanded(
        child: ListView.builder(reverse: true, itemCount: list.length, itemBuilder: (_, i) => Bubble(list[list.length - 1 - i])),
      ),
      InputBar(session: session),
    ]);
  }

  Widget tasks() {
    final todos = widget.store.todos;
    final clock = '${focusLeft ~/ 60}:${(focusLeft % 60).toString().padLeft(2, '0')}';
    return ListView(children: [
      Card(
        child: ListTile(
          leading: const Icon(Icons.timer_outlined),
          title: Text(focusLeft > 0 ? 'Focusing $clock' : 'Focus timer (25 min)'),
          subtitle: const Text('Runs while the app is open'),
          trailing: FilledButton(
              onPressed: () => setState(() => focusLeft = focusLeft > 0 ? 0 : 25 * 60),
              child: Text(focusLeft > 0 ? 'Stop' : 'Start')),
        ),
      ),
      if (todos.isEmpty) const ListTile(title: Text('Say “add buy milk” in chat.')),
      for (var i = 0; i < todos.length; i++)
        CheckboxListTile(
          value: false,
          title: Text(todos[i]),
          onChanged: (_) async {
            setState(() => todos.removeAt(i));
            session.feel(excited);
            await widget.store.save();
          },
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ListenableBuilder(
              listenable: session,
              builder: (_, __) => [
                buddy,
                chat,
                tasks,
                () => Settings(store: widget.store, changed: () => setState(() {})),
              ][tab](),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 64,
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.face_outlined), selectedIcon: Icon(Icons.face), label: 'Buddy'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.check_circle_outline), selectedIcon: Icon(Icons.check_circle), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
