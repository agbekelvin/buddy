import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Slide-up panel with the full text.
void showFull(BuildContext context, String title, String body, {Color color = const Color(0xFFD7E3FF)}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF111113),
    builder: (_) => SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(children: [
          ListTile(
              title: Text(title),
              trailing: IconButton(icon: const Icon(Icons.copy), onPressed: () => Clipboard.setData(ClipboardData(text: body)))),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SizedBox(width: double.infinity, child: SelectableText(body, style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: color))),
            ),
          ),
        ]),
      ),
    ),
  );
}

/// Small >_ pill. It shimmers while Buddy is working; tap to see the details.
class ToolChip extends StatefulWidget {
  const ToolChip({super.key, required this.label, this.detail = '', this.working = false});
  final String label;
  final String detail;
  final bool working;
  @override
  State<ToolChip> createState() => _ToolChipState();
}

class _ToolChipState extends State<ToolChip> with SingleTickerProviderStateMixin {
  late final wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.working) wave.repeat();
  }

  @override
  void didUpdateWidget(ToolChip old) {
    super.didUpdateWidget(old);
    if (!widget.working) {
      wave.stop();
    } else if (!wave.isAnimating) {
      wave.repeat();
    }
  }

  @override
  void dispose() {
    wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget label = Text(widget.label, style: const TextStyle(color: Colors.white, fontSize: 13));
    if (widget.working) {
      final text = label;
      label = AnimatedBuilder(
        animation: wave,
        builder: (_, __) => ShaderMask(
          shaderCallback: (r) => LinearGradient(
            begin: Alignment(-3 + 6 * wave.value, 0),
            end: Alignment(-1 + 6 * wave.value, 0),
            colors: const [Colors.white30, Colors.white, Colors.white30],
          ).createShader(r),
          child: text,
        ),
      );
    }
    // No terminal icon unless a command is involved.
    if (widget.detail.isEmpty) {
      return Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: label));
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ActionChip(
          avatar: const Icon(Icons.terminal, size: 16, color: Color(0xFF6CFF8F)),
          label: label,
          shape: const StadiumBorder(),
          onPressed: () => showFull(context, 'Terminal', widget.detail, color: const Color(0xFF6CFF8F)),
        ),
      ),
    );
  }
}

/// Short error line with the full log behind "Details".
class ErrorCard extends StatelessWidget {
  const ErrorCard(this.log, {super.key});
  final String log;
  @override
  Widget build(BuildContext context) {
    final title = log.split('\n').first;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(color: const Color(0xFFFFD9D9), borderRadius: BorderRadius.circular(16)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(title.contains('No internet') ? Icons.wifi_off : Icons.error_outline, size: 18, color: const Color(0xFFB3261E)),
          const SizedBox(width: 8),
          Flexible(child: Text(title, style: const TextStyle(color: Color(0xFF7A1710), fontSize: 13))),
          TextButton(onPressed: () => showFull(context, title, log, color: const Color(0xFFFF8A80)), child: const Text('Details', style: TextStyle(color: Color(0xFFB3261E)))),
        ]),
      ),
    );
  }
}
