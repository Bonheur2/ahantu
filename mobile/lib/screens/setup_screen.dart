import 'package:flutter/material.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import 'auth_card.dart';

/// Shown once, right after the phone is connected with the one-time code.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save(AppSession s) async {
    final u = _user.text.trim().toLowerCase();
    final p = _pass.text;
    if (!RegExp(r'^[a-z0-9._-]{3,30}$').hasMatch(u)) return setState(() => _error = 'Username: 3 to 30 letters, numbers, dot, dash or underscore.');
    if (p.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(p) || !RegExp(r'\d').hasMatch(p)) return setState(() => _error = 'Password needs at least 8 characters, with letters and numbers.');
    if (p != _confirm.text) return setState(() => _error = 'The passwords do not match.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await s.setCredentials(u, p);
    } on ApiException catch (e) {
      if (e.status == 410) {
        await s.deviceRemoved();
      } else if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return AuthScaffold(
      title: 'Create your login',
      subtitle: 'You are connected. Choose a username and password to sign in with next time.',
      children: [
        fieldLabel('Username'),
        TextField(controller: _user, autocorrect: false, enableSuggestions: false, decoration: const InputDecoration(hintText: 'e.g. jean.k')),
        const SizedBox(height: 14),
        fieldLabel('Password'),
        PasswordField(controller: _pass, hint: 'At least 8 characters'),
        const SizedBox(height: 14),
        fieldLabel('Confirm password'),
        PasswordField(controller: _confirm, onSubmitted: _busy ? null : () => _save(s)),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: C.red))),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy ? null : () => _save(s),
          child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: C.ink)) : const Text('Save and continue'),
        ),
      ],
    );
  }
}
