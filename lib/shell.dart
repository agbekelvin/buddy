import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  Widget chat() {
    final s = widget.store;
    final list = [...session.chat.messages, if (session.busy) Message('Thinking…', false)];
    return Column(children: [
      Bounce(
        onTap: () => session.feel(excited),
        onDoubleTap: () => session.feel(love),
        child: Avatar(mood: session.mood, size: list.isEmpty ? 170 : 72, music: music, cat: s.cat, tint: s.tint),
      ),
      Expanded(
        child: list.isEmpty
            ? Center(child: Text('Hey ${s.name}! What’s new?', style: const TextStyle(fontSize: 22)))
            : ListView.builder(reverse: true, itemCount: list.length, itemBuilder: (_, i) => Bubble(list[list.length - 1 - i])),
      ),
      SizedBox(
        height: 48,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final q in ['Tell me a joke', 'Focus 25', 'My list', 'Flip a coin'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                  shape: const StadiumBorder(),
                  label: Text(q),
                  onPressed: () => q == 'Focus 25' ? setState(() => focusLeft = 25 * 60) : session.send(q)),
            ),
        ]),
      ),
      Row(children: [
        Expanded(child: InputBar(session: session)),
        IconButton.filledTonal(onPressed: () => session.open(), icon: const Icon(Icons.edit_outlined)),
      ]),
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

  String query = '';

  void openSettings() {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(),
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
        ),
      ),
    );
  }

  Widget drawer() {
    return Drawer(
      child: SafeArea(
        child: StatefulBuilder(
          builder: (context, redraw) => Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                onChanged: (v) => redraw(() => query = v),
                decoration: InputDecoration(
                    hintText: 'Search',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none)),
              ),
            ),
            Expanded(
              child: ListView(children: [
                for (final c in widget.store.chats
                    .where((c) => c.messages.any((m) => m.text.toLowerCase().contains(query.toLowerCase())))
                    .take(20))
                  ListTile(
                    leading: const Icon(Icons.chat_bubble_outline),
                    title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    selected: c.id == session.chat.id,
                    onTap: () {
                      session.open(c);
                      setState(() => tab = 0);
                      Navigator.pop(context);
                    },
                  ),
              ]),
            ),
            ListTile(leading: const Icon(Icons.settings), title: const Text('Settings'), onTap: openSettings),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: drawer(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            Row(children: [
              Builder(
                builder: (c) => PopupMenuButton<String>(
                  icon: const Icon(Icons.menu),
                  onSelected: (v) {
                    if (v == 'new') session.open();
                    if (v == 'list') Scaffold.of(c).openDrawer();
                    if (v == 'mood') session.feel(moods[(moods.indexOf(session.mood) + 1) % moods.length]);
                    if (v == 'bubble') overlay.invokeMethod('start');
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'new', child: Text('New chat')),
                    PopupMenuItem(value: 'list', child: Text('Chat list and settings')),
                    PopupMenuItem(value: 'mood', child: Text('Try a mood')),
                    PopupMenuItem(value: 'bubble', child: Text('Turn on bubble')),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Chat')),
                      ButtonSegment(value: 1, label: Text('Tasks')),
                    ],
                    selected: {tab},
                    onSelectionChanged: (v) => setState(() => tab = v.first),
                  ),
                ),
              ),
              IconButton.filledTonal(onPressed: () => SystemNavigator.pop(), icon: const Icon(Icons.close)),
            ]),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(tab == 0 ? 'Chat' : 'Tasks',
                    style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(widget.store.apiKey.isEmpty ? 'Offline basics' : 'Online AI',
                  style: const TextStyle(color: Colors.grey)),
            ),
            Expanded(child: ListenableBuilder(listenable: session, builder: (_, __) => tab == 0 ? chat() : tasks())),
          ]),
        ),
      ),
    );
  }
}
