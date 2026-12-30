import 'package:flutter/material.dart';
import 'emotion.dart';
import 'screens.dart';
import 'store.dart';

class Settings extends StatelessWidget {
  const Settings({super.key, required this.store, required this.changed});
  final Store store;
  final VoidCallback changed;

  Widget field(String label, String value, Future<void> Function(String) save, {bool secret = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TextFormField(
          initialValue: value,
          obscureText: secret,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
          onChanged: save,
        ),
      );

  Widget action(IconData icon, String label, String method) =>
      ListTile(leading: Icon(icon), title: Text(label), onTap: () => overlay.invokeMethod(method));

  @override
  Widget build(BuildContext context) => ListView(children: [
        const Text('Settings', style: TextStyle(fontSize: 30)),
        field('Your name', store.name, store.setName),
        field('Buddy name', store.botName, (v) => store.prefs.setString('bot', v)),
        SwitchListTile(
          title: const Text('Cat avatar'),
          value: store.cat,
          onChanged: (v) async {
            await store.prefs.setBool('cat', v);
            changed();
          },
        ),
        Wrap(spacing: 12, children: [
          for (final m in moods)
            GestureDetector(
              onTap: () async {
                await store.prefs.setInt('tint', moods.indexOf(m));
                changed();
              },
              child: CircleAvatar(
                  radius: 16,
                  backgroundColor: m.color,
                  child: store.tint == m.color ? const Icon(Icons.check, size: 18) : null),
            ),
        ]),
        action(Icons.bubble_chart, 'Turn on floating bubble', 'start'),
        action(Icons.cancel_outlined, 'Turn off floating bubble', 'stop'),
        action(Icons.screen_search_desktop_outlined, 'Screen reading', 'screen_settings'),
        action(Icons.library_music_outlined, 'Allow music files', 'storage'),
        action(Icons.movie_outlined, 'Detect music and movies (notification access)', 'media_settings'),
        SwitchListTile(
          title: const Text('Use Groq instead of Claude'),
          value: store.useGroq,
          onChanged: (v) async {
            await store.prefs.setBool('useGroq', v);
            changed();
          },
        ),
        field('Anthropic API key', store.claudeKey, store.setApiKey, secret: true),
        field('Groq API key', store.groqKey, (v) => store.prefs.setString('groqKey', v.trim()), secret: true),
      ]);
}
