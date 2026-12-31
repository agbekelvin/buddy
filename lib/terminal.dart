import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'runner.dart';

/// Android's own shell, working inside the app's private "projects" folder.
class Shell {
  static String? cwd;

  static Process? running;

  static Future<String> run(String command, {void Function(String)? onOutput}) async {
    if (cwd == null) {
      final files = await const MethodChannel('buddy/overlay').invokeMethod<String>('files_dir');
      cwd = (await Directory('$files/projects').create(recursive: true)).path;
    }
    // Ignore a copied "$ " prompt at the start of a line.
    command = command.replaceAll(RegExp(r'^\s*\$\s+', multiLine: true), '');
    final inline = RegExp(r"""^python3?\s+-c\s+(["'])([\s\S]*)\1\s*$""").firstMatch(command.trim());
    if (inline != null) return runCode('python', inline.group(2)!);
    // python file.py is handled by the built-in Python.
    final py = RegExp(r'^python3?\s+(\S+\.py)\s*$').firstMatch(command.trim());
    if (py != null) {
      final file = File('$cwd/${py.group(1)}');
      return await file.exists() ? runCode('python', await file.readAsString()) : 'No such file: ${py.group(1)}';
    }
    final process = await Process.start('/system/bin/sh', ['-c', 'cd "$cwd"\n$command\necho "__CWD__\$(pwd)"'],
        environment: {'HOME': cwd!});
    running = process;
    final killer = Timer(const Duration(seconds: 120), process.kill);
    var out = '';
    Future<void> collect(Stream<List<int>> stream) => stream.transform(const Utf8Decoder(allowMalformed: true)).forEach((chunk) {
          out += chunk;
          if (out.length > 8000) out = out.substring(out.length - 6000);
          onOutput?.call(out.split('__CWD__').first);
        });
    await Future.wait([collect(process.stdout), collect(process.stderr)]);
    killer.cancel();
    running = null;
    final mark = out.lastIndexOf('__CWD__');
    if (mark >= 0) {
      cwd = out.substring(mark + 7).split('\n').first.trim();
      out = out.substring(0, mark);
    }
    return out.trimRight();
  }
}

class TerminalScreen extends StatefulWidget {
  const TerminalScreen({super.key});
  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  static final lines = <String>['Try: mkdir app && cd app', 'echo "print(2+2)" > main.py', 'python main.py'];
  final input = TextEditingController();
  bool busy = false;

  Future<void> download() async {
    if (busy) return;
    setState(() => busy = true);
    // Always copy the whole projects folder, whatever folder we are in.
    const target = '/sdcard/Download/BuddyProjects';
    final files = await const MethodChannel('buddy/overlay').invokeMethod<String>('files_dir');
    final out = await Shell.run('mkdir -p $target && cp -r "$files/projects/." $target && echo SAVED');
    final saved = out.contains('SAVED');
    lines.add(saved ? 'Saved to Downloads/BuddyProjects' : '$out\nAllow “All files” for Pocket Buddy, then tap download again.');
    if (!saved) await const MethodChannel('buddy/overlay').invokeMethod('all_files');
    if (mounted) setState(() => busy = false);
  }

  Future<void> submit(String command) async {
    if (command.trim().isEmpty || busy) return;
    input.clear();
    if (command.trim() == 'clear') return setState(lines.clear);
    setState(() {
      busy = true;
      lines.add('\$ $command');
    });
    lines.add('');
    final at = lines.length - 1;
    try {
      lines[at] = await Shell.run(command, onOutput: (text) {
        if (mounted) setState(() => lines[at] = text);
      });
    } catch (e) {
      lines[at] = '$e';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 13, color: Color(0xFF6CFF8F));
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(Shell.cwd?.split('/').last ?? 'Terminal'),
        actions: [
          if (busy) IconButton(onPressed: () => Shell.running?.kill(), icon: const Icon(Icons.stop)),
          IconButton(tooltip: 'Save to Downloads', onPressed: busy ? null : download, icon: const Icon(Icons.download)),
          IconButton(onPressed: busy ? null : () => setState(lines.clear), icon: const Icon(Icons.delete_sweep_outlined)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: lines.length,
              itemBuilder: (_, i) => SelectableText(lines[lines.length - 1 - i], style: mono),
            ),
          ),
          if (busy) const LinearProgressIndicator(minHeight: 2),
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final key in ['ls', 'cd ', 'cd ..', 'mkdir ', 'cat ', 'echo ', 'python ', '/', '>', '-', '"'])
                TextButton(
                    onPressed: () {
                      input.text += key;
                      input.selection = TextSelection.collapsed(offset: input.text.length);
                    },
                    child: Text(key.trim(), style: mono)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: input,
              style: mono,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.send,
              onSubmitted: submit,
              decoration: const InputDecoration(prefixText: '\$ ', prefixStyle: mono),
            ),
          ),
        ]),
      ),
    );
  }
}
