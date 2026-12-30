import 'dart:async';
import 'package:flutter/cupertino.dart' show CupertinoSlidingSegmentedControl;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'emotion.dart';
import 'home.dart';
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
  int tab = 2, focusLeft = 0, seconds = 0;
  bool music = false;
  String media = 'none', playing = '';

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (++seconds % 3 == 0) {
        final now = (await overlay.invokeMethod('media') as List).cast<String>();
        if (!mounted) return;
        if (now[0] != media || now[1] != playing) {
          setState(() {
            media = now[0];
            playing = now[1];
            music = media == 'music';
          });
          if (media != 'none') session.feel(media == 'video' ? surprised : excited);
        }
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

  Widget home() {
    final s = widget.store;
    final last = session.chat.messages.isEmpty ? null : session.chat.messages.last;
    final status = session.busy
        ? 'Thinking…'
        : media == 'music'
            ? '🎵 Listening with you  $playing'
            : media == 'video'
                ? '🎬 Watching with you  $playing'
                : last == null || last.me
                    ? 'Hey ${s.name}. Ask me anything.'
                    : last.text;
    Widget round(IconData icon, VoidCallback onTap) =>
        Glass(child: IconButton(onPressed: onTap, icon: Icon(icon, color: Colors.white)));
    return Column(children: [
      Row(children: [round(Icons.close, () => SystemNavigator.pop())]),
      Text(s.botName.toUpperCase(),
          style: const TextStyle(fontSize: 34, letterSpacing: 14, color: Colors.white)),
      Expanded(
        child: Orb(
          mood: session.mood,
          active: session.busy || media != 'none',
          child: Bounce(
            onTap: () => session.feel(laughing),
            onDoubleTap: () => session.feel(love),
            child: Avatar(mood: session.mood, size: 120, music: music, cat: s.cat, tint: s.tint),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: status.startsWith('⚠')
            ? Bubble(Message(status, false))
            : Text(status,
                maxLines: 4, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
      ),
      Glass(child: Padding(padding: const EdgeInsets.all(6), child: InputBar(session: session, hint: 'Ask ${s.botName} anything…'))),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        round(Icons.settings_outlined, () => openSettings(false)),
        round(Icons.fingerprint, () => overlay.invokeMethod('start')),
        round(Icons.chat_bubble_outline, () => setState(() => tab = 0)),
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

  void openSettings([bool fromDrawer = true]) {
    if (fromDrawer) Navigator.pop(context);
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
            ListTile(leading: const Icon(Icons.settings), title: const Text('Settings'), onTap: () => openSettings()),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (tab == 2) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ListenableBuilder(listenable: session, builder: (_, __) => home()),
          ),
        ),
      );
    }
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
                  child: CupertinoSlidingSegmentedControl<int>(
                    groupValue: tab,
                    children: const {0: Text('Chat'), 1: Text('Tasks')},
                    onValueChanged: (v) => setState(() => tab = v ?? 0),
                  ),
                ),
              ),
              IconButton.filledTonal(onPressed: () => setState(() => tab = 2), icon: const Icon(Icons.close)),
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
