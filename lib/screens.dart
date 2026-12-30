import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'emotion.dart';
import 'home.dart';
import 'main_screen.dart';
import 'store.dart';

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
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Colors.black,
        body: Stack(alignment: Alignment.center, children: [
          Orb(mood: happy, active: true),
          Text('BUDDY', style: TextStyle(fontSize: 30, letterSpacing: 14, fontWeight: FontWeight.w200, color: Colors.white)),
        ]),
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
    const titles = ['Meet your Buddy', 'What should I call you?', 'Let me float'];
    const texts = [
      'Chat, ask about your screen, write and run code.',
      'I’ll use it when we talk.',
      'Allow “Display over other apps” so I can stay with you.',
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const Expanded(child: Orb(mood: happy)),
            Glass(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(titles[step], textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, color: Colors.white)),
                  const SizedBox(height: 10),
                  Text(texts[step], textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                  if (step == 1)
                    TextField(textAlign: TextAlign.center, style: const TextStyle(color: Colors.white), onChanged: (v) => name = v,
                        decoration: const InputDecoration(hintText: 'Your name')),
                  if (step == 2)
                    TextButton(onPressed: () => overlay.invokeMethod('start'), child: const Text('Turn on bubble')),
                  const SizedBox(height: 20),
                  FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, minimumSize: const Size.fromHeight(50)),
                      onPressed: next,
                      child: Text(step == 2 ? 'Get started' : 'Continue')),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < 3; i++)
                Container(
                    width: i == step ? 22 : 7,
                    height: 7,
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: i == step ? Colors.white : Colors.white24, borderRadius: BorderRadius.circular(4))),
            ]),
          ]),
        ),
      ),
    );
  }
}
