import 'package:flutter/material.dart';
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

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void send() {
    if (widget.session.busy) return;
    widget.session.send(input.text);
    input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(
        child: TextField(
          controller: input,
          minLines: 1,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: widget.hint,
            isDense: true,
            filled: true,
            fillColor: colors.surfaceContainer,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
          ),
        ),
      ),
      const SizedBox(width: 6),
      IconButton.filled(onPressed: send, iconSize: 18, icon: const Icon(Icons.arrow_upward)),
    ]);
  }
}

class Bubble extends StatelessWidget {
  const Bubble(this.message, {super.key});
  final Message message;
  @override
  Widget build(BuildContext context) {
    final text = SelectableText(message.text,
        style: TextStyle(height: 1.35, color: message.me ? Colors.black : null));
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
    if (!message.me) return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: text);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(left: 48, top: 3, bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(22).copyWith(bottomRight: const Radius.circular(6))),
        child: text,
      ),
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
