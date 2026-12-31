import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'home.dart';
import 'session.dart';
import 'store.dart';
import 'tool_ui.dart';

class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    Widget glow(Alignment a, Color c, Widget w) => DecoratedBox(
        decoration: BoxDecoration(
            gradient: RadialGradient(center: a, radius: 0.9, colors: [c, c.withAlpha(0)])),
        child: w);
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: glow(const Alignment(-0.7, -0.6), const Color(0x997C7CF0),
          glow(const Alignment(0.8, 0.5), const Color(0x99FF8FC4), child)),
    );
  }
}

class InputBar extends StatefulWidget {
  const InputBar({super.key, required this.session, this.hint = 'Message Buddy'});
  final Session session;
  final String hint;
  @override
  State<InputBar> createState() => _InputBarState();
}

class _InputBarState extends State<InputBar> {
  final input = TextEditingController();
  String? file;

  Future<void> attach() async {
    final picked = await const MethodChannel('buddy/overlay').invokeMethod<String>('pick_file');
    if (mounted && picked != null) setState(() => file = picked);
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void send() {
    if (widget.session.busy) return;
    final typed = input.text.trim();
    widget.session.send(file == null ? typed : '${typed.isEmpty ? 'Explain this file.' : typed}\n$file');
    input.clear();
    setState(() => file = null);
  }

  @override
  Widget build(BuildContext context) {
    // "Edit" puts the old question back in the box.
    final draft = widget.session.draft;
    if (draft != null) {
      widget.session.draft = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => input.text = draft);
    }
    return Glass(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          IconButton(onPressed: attach, icon: Icon(file == null ? Icons.add : Icons.attach_file, color: Colors.white70)),
          Expanded(
            child: TextField(
              controller: input,
              minLines: 1,
              maxLines: 4,
              style: const TextStyle(color: Colors.white, fontSize: 16.5),
              decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: const TextStyle(color: Colors.white38),
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ),
          IconButton(
              onPressed: widget.session.busy ? widget.session.stop : send,
              iconSize: 22,
              style: IconButton.styleFrom(backgroundColor: Colors.white12),
              icon: Icon(widget.session.busy ? Icons.stop : Icons.send_outlined, color: Colors.white)),
        ]),
      ),
    );
  }
}

class Bubble extends StatelessWidget {
  const Bubble(this.message, {super.key, this.onRun, this.typing = false});
  final bool typing;
  final void Function(String code, String language)? onRun;
  final Message message;

  @override
  Widget build(BuildContext context) {
    final body = message.text;
    if (message.me) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(left: 48, top: 3, bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
              color: const Color(0xFF0B1670),
              borderRadius: BorderRadius.circular(22).copyWith(bottomRight: const Radius.circular(6))),
          child: SelectableText(body, style: const TextStyle(fontSize: 16.5, height: 1.4, color: Colors.white)),
        ),
      );
    }
    if (body.startsWith('⚠')) return ErrorCard(body.substring(2));
    if (body.startsWith('⏳')) {
      final lines = body.substring(1).split('\n');
      return ToolChip(label: lines.first, detail: lines.skip(1).join('\n').replaceAll('```terminal', '').replaceAll('```', ''), working: true);
    }
    // Plain new replies appear bit by bit.
    if (typing && !body.contains('```')) {
      final text = body.replaceAll('**', '').replaceAll('`', '');
      return TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: text.characters.length),
        duration: Duration(milliseconds: (text.length * 10).clamp(200, 3000)),
        builder: (_, n, __) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: SelectableText(text.characters.take(n).toString(), style: const TextStyle(fontSize: 16.5, height: 1.55)),
        ),
      );
    }
    // Odd pieces between ``` fences are code. Terminal runs are grouped into one chip.
    final parts = body.split('```');
    final runs = [
      for (var i = 1; i < parts.length; i += 2)
        if (parts[i].startsWith('terminal')) parts[i].substring(8).trim()
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (runs.isNotEmpty) ToolChip(label: runs.length == 1 ? 'Ran 1 command' : 'Ran ${runs.length} commands', detail: runs.join('\n\n')),
        for (var i = 0; i < parts.length; i++)
          if (i.isOdd && !parts[i].startsWith('terminal'))
            codeCard(context, parts[i])
          else if (i.isEven && parts[i].trim().isNotEmpty)
            SelectableText(parts[i].trim().replaceAll('**', '').replaceAll('`', ''), style: const TextStyle(fontSize: 16.5, height: 1.55)),
      ]),
    );
  }

  // Small preview box; "Full view" opens the whole file.
  Widget codeCard(BuildContext context, String raw) {
    final cut = raw.indexOf('\n');
    final language = cut > 0 ? raw.substring(0, cut).trim() : '';
    final code = raw.substring(cut + 1).trimRight();
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFF1C1C1E), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const SizedBox(width: 12),
          Expanded(child: Text(language.isEmpty ? 'code' : language, style: const TextStyle(color: Colors.white54, fontSize: 12))),
          TextButton(onPressed: () => showFull(context, language.isEmpty ? 'Code' : language, code), child: const Text('Full view')),
          if (onRun != null) IconButton(iconSize: 18, onPressed: () => onRun!(code, language), icon: const Icon(Icons.play_arrow, color: Colors.white)),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Text(code, maxLines: 5, overflow: TextOverflow.fade, style: const TextStyle(fontFamily: 'monospace', fontSize: 12, color: Color(0xFFD7E3FF))),
        ),
      ]),
    );
  }
}

/// Squash and spring back when tapped.
class Bounce extends StatefulWidget {
  const Bounce({super.key, required this.child, required this.onTap, this.onDoubleTap});
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;
  @override
  State<Bounce> createState() => _BounceState();
}

class _BounceState extends State<Bounce> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) => setState(() => down = false),
        onTapCancel: () => setState(() => down = false),
        onTap: widget.onTap,
        onDoubleTap: widget.onDoubleTap,
        child: AnimatedScale(
          scale: down ? 0.75 : 1,
          duration: Duration(milliseconds: down ? 90 : 500),
          curve: down ? Curves.easeOut : Curves.elasticOut,
          child: widget.child,
        ),
      );
}
