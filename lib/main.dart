import 'package:flutter/material.dart';
import 'brain.dart';
import 'screens.dart';
import 'store.dart';

const accent = Color(0xFFF0A81C);

ThemeData theme(Brightness b) {
  final dark = b == Brightness.dark;
  return ThemeData(
    brightness: b,
    fontFamily: 'Nunito',
    colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: b).copyWith(
        primary: accent,
        onPrimary: Colors.black,
        surface: dark ? const Color(0xFF0F1013) : const Color(0xFFF2F2F7),
        surfaceContainer: dark ? const Color(0xFF1C1C1E) : Colors.white),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await Store.load();
  runApp(MaterialApp(
    title: 'Pocket Buddy',
    navigatorKey: navigator,
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    home: Splash(store: store),
  ));
}
