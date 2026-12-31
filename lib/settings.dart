import 'package:flutter/material.dart';
import 'emotion.dart';
import 'screens.dart';
import 'store.dart';

class Settings extends StatelessWidget {
  const Settings({super.key, required this.store, required this.changed});
  final Store store;
  final VoidCallback changed;

  Widget section(String title, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 8), child: Text(title, style: const TextStyle(color: Colors.white54))),
        Material(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 16, color: Colors.white12),
              children[i],
            ],
          ]),
        ),
      ]);

  Widget field(String label, String value, Future<void> Function(String) save, {bool secret = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: TextFormField(
          initialValue: value,
          obscureText: secret,
          decoration: InputDecoration(labelText: label, border: InputBorder.none),
          onChanged: save,
        ),
      );

  Widget action(IconData icon, String label, String method) => ListTile(
      leading: Icon(icon), title: Text(label), trailing: const Icon(Icons.chevron_right, color: Colors.white38), onTap: () => overlay.invokeMethod(method));

  Widget toggle(String label, bool value, String key) => SwitchListTile(
        title: Text(label),
        value: value,
        onChanged: (v) async {
          await store.prefs.setBool(key, v);
          changed();
        },
      );

  @override
  Widget build(BuildContext context) => ListView(children: [
        section('Profile', [
          field('Your name', store.name, store.setName),
          field('Buddy name', store.botName, (v) => store.prefs.setString('bot', v)),
        ]),
        section('Look', [
          toggle('Cat avatar', store.cat, 'cat'),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(spacing: 12, runSpacing: 12, children: [
              for (final m in moods)
                GestureDetector(
                  onTap: () async {
                    await store.prefs.setInt('tint', moods.indexOf(m));
                    changed();
                  },
                  child: CircleAvatar(radius: 16, backgroundColor: m.color, child: store.tint == m.color ? const Icon(Icons.check, size: 18) : null),
                ),
            ]),
          ),
        ]),
        section('AI', [
          toggle('Use Groq instead of Claude', store.useGroq, 'useGroq'),
          field('Anthropic API key', store.claudeKey, store.setApiKey, secret: true),
          field('Groq API key', store.groqKey, (v) => store.prefs.setString('groqKey', v.trim()), secret: true),
        ]),
        section('Memory (${store.memory.length})', [
          for (final fact in store.memory) ListTile(dense: true, title: Text(fact)),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Clear memory'),
            onTap: () async {
              await store.prefs.remove('memory');
              changed();
            },
          ),
        ]),
        section('Floating bubble', [
          action(Icons.bubble_chart_outlined, 'Turn on', 'start'),
          action(Icons.cancel_outlined, 'Turn off', 'stop'),
        ]),
        section('Permissions', [
          action(Icons.screen_search_desktop_outlined, 'Screen reading', 'screen_settings'),
          action(Icons.movie_outlined, 'Music and movie detection', 'media_settings'),
          action(Icons.library_music_outlined, 'Music files', 'storage'),
          action(Icons.folder_open, 'All files (terminal can use /sdcard)', 'all_files'),
        ]),
        const SizedBox(height: 24),
      ]);
}
