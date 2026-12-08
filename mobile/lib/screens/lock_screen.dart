import 'package:flutter/material.dart';

import '../session.dart';
import '../theme.dart';
import 'auth_card.dart';

/// Shown every time the app is opened from scratch.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pass = TextEditingController();
  bool _wrong = false;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _forgot(AppSession s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Forgot your password?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        content: const Text('This clears the app on this phone, including notes and plans. Ask the admin for a new pairing code, then set a new login.', style: TextStyle(fontSize: 14, color: C.body)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.redDark, foregroundColor: Colors.white, shape: const RoundedRectangleBorder()),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset this phone'),
          ),
        ],
      ),
    );
    if (ok == true) await s.resetLocal();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    void submit() {
      if (!s.unlock(_pass.text)) setState(() => _wrong = true);
    }

    return AuthScaffold(
      title: 'Welcome back',
      subtitle: 'Enter your password to open ${s.deviceName ?? 'the app'}.',
      children: [
        fieldLabel('Password'),
        PasswordField(controller: _pass, onSubmitted: submit),
        if (_wrong) const Padding(padding: EdgeInsets.only(top: 14), child: Text('Incorrect password.', textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: C.red))),
        const SizedBox(height: 20),
        FilledButton(onPressed: submit, child: const Text('Sign in')),
        TextButton(onPressed: () => _forgot(s), child: const Text('Forgot password?')),
      ],
    );
  }
}
