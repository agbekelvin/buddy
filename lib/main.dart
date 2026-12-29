import 'package:flutter/material.dart';
import 'screens.dart';
import 'store.dart';

const accent = Color(0xFF5B5BEA);

ThemeData theme(Brightness b) {
  final dark = b == Brightness.dark;
  return ThemeData(
    brightness: b,
    fontFamily: 'Nunito',
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: b).copyWith(
        primary: accent,
        onPrimary: Colors.white,
        surface: dark ? const Color(0xFF121429) : const Color(0xFFEEF0FB),
        surfaceContainer: dark ? const Color(0xFF23264A) : Colors.white),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await Store.load();
  runApp(MaterialApp(
    title: 'Pocket Buddy',
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    home: Splash(store: store),
  ));
}
