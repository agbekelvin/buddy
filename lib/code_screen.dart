import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Editor, live preview and console. HTML/JS runs directly; Python runs with Pyodide (needs internet).
class CodeScreen extends StatefulWidget {
  const CodeScreen({super.key, this.code = '', this.language = 'html', required this.ask});
  final String code;
  final String language;
  final void Function(String) ask;
  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  late final editor = TextEditingController(text: widget.code);
  late bool python = widget.language.startsWith('py');
  late final WebViewController web;
  final logs = <String>[];
  int view = 0;

  @override
  void initState() {
    super.initState();
    web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setOnConsoleMessage((m) {
        if (mounted) setState(() => logs.add('${m.level.name}: ${m.message}'));
      });
  }

  @override
  void dispose() {
    editor.dispose();
    super.dispose();
  }

  void run() {
    final source = jsonEncode(editor.text).replaceAll('<', '\\u003c');
    final page = python
        ? '<pre id="o">Loading Python…</pre><script src="https://cdn.jsdelivr.net/pyodide/v0.26.4/full/pyodide.js"></script>'
            '<script>const o=document.getElementById("o");const out=t=>{o.textContent+=t+"\\n";console.log(t)};'
            '(async()=>{try{const py=await loadPyodide();o.textContent="";py.setStdout({batched:out});py.setStderr({batched:out});'
            'await py.runPythonAsync($source)}catch(e){o.textContent+=e;console.error(String(e))}})()</script>'
        : '<script>onerror=(m,s,l)=>console.error(m+" (line "+l+")")</script>${editor.text}';
    setState(() {
      logs.clear();
      view = 1;
    });
    web.loadHtmlString('<meta name="viewport" content="width=device-width,initial-scale=1">$page');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          centerTitle: true,
          leading: IconButton.filledTonal(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          title: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: 0, label: Text('Code')), ButtonSegment(value: 1, label: Text('Preview'))],
            selected: {view},
            // Opening Preview runs the latest code.
            onSelectionChanged: (v) => v.first == 1 ? run() : setState(() => view = 0),
          ),
          actions: [
            IconButton.filledTonal(
                onPressed: () => Clipboard.setData(ClipboardData(text: editor.text)), icon: const Icon(Icons.copy)),
          ],
        ),
        backgroundColor: Colors.black,
        floatingActionButton: FloatingActionButton.small(
          tooltip: 'Ask Buddy',
          onPressed: () {
            widget.ask('Help me fix this code.\n```${python ? 'python' : 'html'}\n${editor.text}\n```\nConsole:\n${logs.join('\n')}');
            Navigator.pop(context);
          },
          child: Image.asset('assets/buddy.png', width: 30),
        ),
        body: SafeArea(
          child: Column(children: [
            SwitchListTile(dense: true, title: const Text('Python'), value: python, onChanged: (v) => setState(() => python = v)),
            Expanded(
              flex: 3,
              child: IndexedStack(index: view, children: [
                TextField(
                  controller: editor,
                  expands: true,
                  maxLines: null,
                  autocorrect: false,
                  enableSuggestions: false,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                  decoration: const InputDecoration(contentPadding: EdgeInsets.all(12), hintText: 'Write code, then press play'),
                ),
                WebViewWidget(controller: web),
              ]),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                color: Colors.black,
                padding: const EdgeInsets.all(8),
                child: ListView(children: [
                  const Text('Console', style: TextStyle(color: Colors.grey)),
                  for (final l in logs)
                    SelectableText(l,
                        style: TextStyle(fontFamily: 'monospace', fontSize: 12, color: l.startsWith('error') ? const Color(0xFFFF8A80) : Colors.white)),
                ]),
              ),
            ),
          ]),
        ),
      );
}
