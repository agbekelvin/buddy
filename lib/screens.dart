import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'panel.dart';
import 'session.dart';
import 'store.dart';
import 'widgets.dart';

const overlay = MethodChannel('buddy/overlay');
const buddyImage = 'assets/buddy.png';

void go(BuildContext context, Widget page) =>
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => page));

class Splash extends StatefulWidget {
  const Splash({super.key, required this.store});
  final Store store;
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      final s = widget.store;
      go(context, s.name.isEmpty ? Onboarding(store: s) : Home(store: s));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Backdrop(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Image.asset(buddyImage, width: 140),
              const SizedBox(height: 16),
              const Text('Pocket Buddy', style: TextStyle(fontSize: 28)),
            ]),
          ),
        ),
      );
}

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.store});
  final Store store;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int step = 0;
  String name = '';

  Future<void> next() async {
    if (step == 1) {
      if (name.trim().isEmpty) return;
      await widget.store.setName(name);
    }
    if (!mounted) return;
    if (step < 2) {
      setState(() => step++);
    } else {
      go(context, Home(store: widget.store));
    }
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Hey, I’m Buddy!', 'What should I call you?', 'Let me float'];
    const texts = [
      'Tap me to talk. Hold me for the full chat.',
      '',
      'Allow “Display over other apps” so my bubble can stay on your screen.',
    ];
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(children: [
                Image.asset(
                    const [buddyImage, 'assets/images/wave.png', 'assets/images/bubble.png'][step],
                    width: 120),
                const SizedBox(height: 24),
                Text(titles[step], style: const TextStyle(fontSize: 26)),
                const SizedBox(height: 12),
                if (step == 1)
                  TextField(
                      textAlign: TextAlign.center,
                      onChanged: (v) => name = v,
                      decoration: const InputDecoration(hintText: 'Your name'))
                else
                  Text(texts[step], textAlign: TextAlign.center),
                const SizedBox(height: 24),
                if (step == 2)
                  OutlinedButton(
                      onPressed: () => overlay.invokeMethod('start'),
                      child: const Text('Turn on bubble')),
                FilledButton(onPressed: next, child: Text(step == 2 ? 'Done' : 'Next')),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key, required this.store});
  final Store store;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late final session = Session(widget.store);
  late final Timer clock;
  Offset pet = const Offset(24, 320);
  bool popup = false;
  bool panel = false;

  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(seconds: 10), (_) => setState(() {}));
  }

  @override
  void dispose() {
    clock.cancel();
    session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final now = TimeOfDay.now().format(context);
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final x = pet.dx.clamp(0.0, box.maxWidth - 64);
            final y = pet.dy.clamp(0.0, box.maxHeight > 64 ? box.maxHeight - 64 : 0.0);
            return Stack(children: [
              Positioned(
                top: 48,
                left: 0,
                right: 0,
                child: Column(children: [
                  Text(now, style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w300)),
                  const Text('Tap to talk · Hold for chat'),
                ]),
              ),
              Positioned(
                left: x,
                top: y,
                child: GestureDetector(
                  onTap: () => setState(() => popup = !popup),
                  onLongPress: () => setState(() {
                    panel = true;
                    popup = false;
                  }),
                  onPanUpdate: (d) => setState(() => pet = Offset(x, y) + d.delta),
                  child: Image.asset(buddyImage, width: 64),
                ),
              ),
              if (popup)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Card(
                    color: colors.surfaceContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ListenableBuilder(
                        listenable: session,
                        builder: (_, __) => Column(mainAxisSize: MainAxisSize.min, children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 180),
                            child: SingleChildScrollView(
                              reverse: true,
                              child: session.busy
                                  ? const Text('Thinking…')
                                  : session.chat.messages.isEmpty
                                      ? Text('Hey ${widget.store.name}! What’s new?')
                                      : Bubble(session.chat.messages.last),
                            ),
                          ),
                          const SizedBox(height: 8),
                          InputBar(session: session, hint: 'Reply'),
                        ]),
                      ),
                    ),
                  ),
                ),
              if (panel)
                Positioned.fill(
                  top: box.maxHeight * 0.08,
                  child: ChatPanel(session: session, close: () => setState(() => panel = false)),
                ),
            ]);
          }),
        ),
      ),
    );
  }
}
