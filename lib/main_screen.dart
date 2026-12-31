import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'brain.dart';
import 'code_screen.dart';
import 'emotion.dart';
import 'extras.dart';
import 'files.dart';
import 'home.dart';
import 'screens.dart';
import 'session.dart';
import 'settings.dart';
import 'store.dart';
import 'terminal.dart';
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
  int tab = 2, seconds = 0;
  String media = 'none', playing = '';

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 3), (_) async {
      // Requests handed over by the floating bubble.
      final ask = await overlay.invokeMethod<String>('take_ask');
      if (ask != null && mounted) {
        setState(() => tab = 2);
        session.send(ask);
      }
      final now = (await overlay.invokeMethod('media') as List).cast<String>();
      if (!mounted) return;
      if (now[0] != media || now[1] != playing) {
        setState(() {
          media = now[0];
          playing = now[1];
        });
        if (media != 'none') session.feel(media == 'video' ? surprised : excited);
      }
      if (!session.busy && DateTime.now().difference(session.lastActive).inSeconds > 60) session.feel(sleepy);
    });
  }

  @override
  void dispose() {
    ticker.cancel();
    session.dispose();
    super.dispose();
  }

  void push(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  void openCode([String code = '', String language = 'html']) => push(CodeScreen(
      code: code,
      language: language,
      ask: (q) {
        setState(() => tab = 0);
        session.send(q);
      }));

  void openSettings() => push(Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: StatefulBuilder(
            builder: (_, redraw) => Settings(
              store: widget.store,
              changed: () {
                redraw(() {});
                setState(() {});
              },
            ),
          ),
        ),
      ));

  // Home is the chat itself: the ring shrinks once you start talking.
  Widget home() {
    final s = widget.store;
    final active = session.busy || media != 'none';
    final list = [...session.chat.messages, if (session.busy) Message(activity.value, false)];
    final status = media == 'music'
        ? '🎵 Listening with you  $playing'
        : media == 'video'
            ? '🎬 Watching with you  $playing'
            : 'Systems online. Ask me anything, ${s.name}.';
    final menu = {
      'New chat': () => session.open(),
      'Chats': () => setState(() => tab = 0),
      'Code': () => openCode(),
      'Terminal': () => push(const TerminalScreen()),
      'Files': () => push(const FilesScreen()),
      'Tasks': () => setState(() => tab = 1),
      'Settings': openSettings,
      'Floating bubble': () => overlay.invokeMethod('start'),
    };
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Builder(builder: (c) => Glass(child: IconButton(onPressed: () => Scaffold.of(c).openDrawer(), icon: const Icon(Icons.menu, color: Colors.white)))),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz, color: Colors.white54),
          color: const Color(0xE61C1C1E),
          onSelected: (v) => menu[v]!(),
          itemBuilder: (_) => [for (final k in menu.keys) PopupMenuItem(value: k, child: Text(k))],
        ),
      ]),
      if (list.isEmpty) ...[
        Expanded(flex: 4, child: Orb(mood: session.mood, active: active)),
        SizedBox(height: 70, child: Orb(mood: session.mood, active: active, wave: true)),
        Padding(padding: const EdgeInsets.all(16), child: Text(status, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60, fontSize: 16))),
      ] else ...[
        Expanded(
          child: ListView.builder(
              reverse: true,
              itemCount: list.length,
              itemBuilder: (_, i) => bubbleAt(list, i)),
        ),
      ],
      InputBar(session: session, hint: 'Ask ${s.botName} anything…'),
    ]);
  }

  Widget bubbleAt(List<Message> list, int i) {
    final m = list[list.length - 1 - i];
    final bubble = Bubble(m, key: ObjectKey(m), onRun: openCode, typing: identical(m, session.fresh));
    if (i != 0 || m.me || session.busy) return bubble;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      bubble,
      Row(children: [
        IconButton(tooltip: 'Retry', iconSize: 18, onPressed: session.retry, icon: const Icon(Icons.refresh, color: Colors.white54)),
        IconButton(tooltip: 'Edit question', iconSize: 18, onPressed: session.edit, icon: const Icon(Icons.edit_outlined, color: Colors.white54)),
      ]),
    ]);
  }

  void say(Future<String> job) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = await job;
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  Widget chat() {
    final list = [...session.chat.messages, if (session.busy) Message(activity.value, false)];
    return Column(children: [
      Expanded(
        child: list.isEmpty
            ? Center(child: Text('What can I help with, ${widget.store.name}?', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24)))
            : ListView.builder(
                reverse: true,
                itemCount: list.length,
                itemBuilder: (_, i) => bubbleAt(list, i),
              ),
      ),
      InputBar(session: session),
    ]);
  }

  Widget tasks() {
    final todos = widget.store.todos;
    if (todos.isEmpty) return const Center(child: Text('Say “add buy milk” in chat.'));
    return ListView(children: [
      for (var i = 0; i < todos.length; i++)
        Card(
          child: CheckboxListTile(
            value: false,
            title: Text(todos[i]),
            onChanged: (_) async {
              setState(() => todos.removeAt(i));
              session.feel(proud);
              await widget.store.save();
            },
          ),
        ),
    ]);
  }

  Widget drawer() {
    Widget item(IconData icon, String label, VoidCallback onTap) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: () {
          Navigator.pop(context);
          onTap();
        });
    return Drawer(
      child: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(children: [
              Padding(padding: const EdgeInsets.all(16), child: Text(widget.store.botName, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700))),
              item(Icons.home_outlined, 'Home', () => setState(() => tab = 2)),
              item(Icons.code, 'Code', openCode),
              item(Icons.terminal, 'Terminal', () => push(const TerminalScreen())),
              item(Icons.folder_outlined, 'Files', () => push(const FilesScreen())),
              item(Icons.check_circle_outline, 'Tasks', () => setState(() => tab = 1)),
              item(Icons.tune, 'Customize', openSettings),
              item(Icons.save_alt, 'Save chats', () => say(exportChats(widget.store))),
              item(Icons.undo, 'Undo file changes', () => say(undoChanges())),
              const Divider(),
              for (final c in widget.store.chats.take(20))
                ListTile(
                  title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () {
                    Navigator.pop(context);
                    session.open(c);
                    setState(() => tab = 0);
                  },
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  session.open();
                  setState(() => tab = 0);
                },
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Chat'),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      drawer: drawer(),
      appBar: tab == 2
          ? null
          : AppBar(
              backgroundColor: Colors.black,
              title: Text(tab == 0 ? widget.store.botName : 'Tasks'),
              actions: [
                IconButton(onPressed: () => session.open(), icon: const Icon(Icons.edit_outlined)),
                IconButton(onPressed: () => setState(() => tab = 2), icon: const Icon(Icons.close)),
              ],
            ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ListenableBuilder(listenable: session, builder: (_, __) => tab == 2 ? home() : tab == 1 ? tasks() : chat()),
        ),
      ),
    );
  }
}
