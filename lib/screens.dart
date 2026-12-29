import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'shell.dart';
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
      'Allow “Display over other apps”. My bubble then appears when you leave the app.',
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

