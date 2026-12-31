import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'home.dart';
import 'session.dart';
import 'store.dart';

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
    return Glass(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          IconButton(visualDensity: VisualDensity.compact, onPressed: attach, icon: Icon(file == null ? Icons.add : Icons.attach_file, color: Colors.white70)),
          Expanded(
            child: TextField(
              controller: input,
              minLines: 1,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: const TextStyle(color: Colors.white38),
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8)),
            ),
          ),
          IconButton(
              onPressed: send,
              visualDensity: VisualDensity.compact,
              iconSize: 18,
              style: IconButton.styleFrom(backgroundColor: Colors.white12),
              icon: const Icon(Icons.send_outlined, color: Colors.white)),
        ]),
      ),
    );
  }
}

class Bubble extends StatelessWidget {
  const Bubble(this.message, {super.key, this.onRun});
  final void Function(String code, String language)? onRun;
  final Message message;
  @override
  Widget build(BuildContext context) {
    final text = SelectableText(message.text,
        style: TextStyle(fontSize: 14, height: 1.3, color: message.me ? Colors.white : null));
    if (!message.me && message.text.startsWith('⚠')) {
      final offline = message.text.contains('No internet');
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFFD9D9), borderRadius: BorderRadius.circular(18)),
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(offline ? Icons.wifi_off : Icons.error_outline, color: const Color(0xFFB3261E)),
          const SizedBox(width: 10),
          Flexible(child: SelectableText(message.text.substring(2), style: const TextStyle(color: Color(0xFF7A1710)))),
        ]),
      );
    }
    if (!message.me) {
      // Odd pieces between ``` fences are code.
      final parts = message.text.split('```');
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < parts.length; i++)
            if (i.isOdd) codeCard(parts[i]) else if (parts[i].trim().isNotEmpty) SelectableText(parts[i].trim(), style: const TextStyle(height: 1.35)),
        ]),
      );
    }
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 48, top: 3, bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        decoration: BoxDecoration(
            color: const Color(0xFF0B1670),
            borderRadius: BorderRadius.circular(22).copyWith(bottomRight: const Radius.circular(6))),
        child: text,
      ),
    );
  }

  Widget codeCard(String raw) {
    final cut = raw.indexOf('\n');
    final language = cut > 0 ? raw.substring(0, cut).trim() : '';
    final code = raw.substring(cut + 1).trimRight();
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(color: language == 'terminal' ? Colors.black : const Color(0xFF2B2B2D), border: Border.all(color: Colors.white12), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const SizedBox(width: 14),
          Expanded(child: Text(language.isEmpty ? 'code' : language, style: const TextStyle(color: Colors.white70))),
          IconButton(iconSize: 18, onPressed: () => Clipboard.setData(ClipboardData(text: code)), icon: const Icon(Icons.copy, color: Colors.white)),
          if (onRun != null && language != 'terminal')
            IconButton(iconSize: 20, onPressed: () => onRun!(code, language), icon: const Icon(Icons.play_arrow, color: Colors.white)),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: SelectableText(code, style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: language == 'terminal' ? const Color(0xFF6CFF8F) : const Color(0xFFD7E3FF))),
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
