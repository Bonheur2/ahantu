import 'package:flutter/material.dart';

import 'screens/lock_screen.dart';
import 'screens/setup_screen.dart';
import 'screens/shell_screen.dart';
import 'screens/pair_screen.dart';
import 'session.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = AppSession();
  runApp(SessionScope(session: session, child: const AhantuApp()));
  session.load();
}

class AhantuApp extends StatelessWidget {
  const AhantuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ahantu',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const _Gate(),
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    if (!session.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: C.yellow)));
    }
    if (!session.paired) return const PairScreen();
    if (!session.credentialsSet) return const SetupScreen();
    if (session.locked) return const LockScreen();
    return const ShellScreen();
  }
}
