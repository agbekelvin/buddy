import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'runner.dart';

/// Android's own shell, working inside the app's private "projects" folder.
class Shell {
  static String? cwd;

  static Future<String> run(String command) async {
    if (cwd == null) {
      final files = await const MethodChannel('buddy/overlay').invokeMethod<String>('files_dir');
      cwd = (await Directory('$files/projects').create(recursive: true)).path;
    }
    // python file.py is handled by the built-in Python.
    final py = RegExp(r'^python3?\s+(\S+\.py)\s*$').firstMatch(command.trim());
    if (py != null) {
      final file = File('$cwd/${py.group(1)}');
      return await file.exists() ? runCode('python', await file.readAsString()) : 'No such file: ${py.group(1)}';
    }
    final process = await Process.start('/system/bin/sh', ['-c', 'cd "$cwd"\n$command\necho "__CWD__\$(pwd)"']);
    final killer = Timer(const Duration(seconds: 30), process.kill);
    const decoder = Utf8Decoder(allowMalformed: true);
    final both = await Future.wait([process.stdout.transform(decoder).join(), process.stderr.transform(decoder).join()]);
    killer.cancel();
    var out = both[0];
    final mark = out.lastIndexOf('__CWD__');
    if (mark >= 0) {
      cwd = out.substring(mark + 7).trim();
      out = out.substring(0, mark);
    }
    final all = '$out${both[1]}'.trimRight();
    return all.length > 6000 ? all.substring(all.length - 6000) : all;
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

  Future<void> submit(String command) async {
    if (command.trim().isEmpty || busy) return;
    input.clear();
    if (command.trim() == 'clear') return setState(lines.clear);
    setState(() {
      busy = true;
      lines.add('\$ $command');
    });
    String out;
    try {
      out = await Shell.run(command);
    } catch (e) {
      out = '$e';
    }
    lines.add(out);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 13, color: Color(0xFF6CFF8F));
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: const Text('Terminal')),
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
