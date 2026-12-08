import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import 'auth_card.dart' show PasswordField;

/// Upper-cases input and inserts the dash: "abcd2345" -> "ABCD-2345".
class _CodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final c = normalizeCode(newValue.text);
    final s = c.length > 8 ? c.substring(0, 8) : c;
    final text = s.length > 4 ? '${s.substring(0, 4)}-${s.substring(4)}' : s;
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class PairScreen extends StatefulWidget {
  const PairScreen({super.key});

  @override
  State<PairScreen> createState() => _PairScreenState();
}

class _PairScreenState extends State<PairScreen> {
  final _url = TextEditingController();
  final _code = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _signIn = false; // already has a login: skip the code
  bool _initialised = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    _code.dispose();
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit(AppSession session) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signIn) {
        await session.signIn(_url.text, _user.text, _pass.text);
      } else {
        await session.pair(_url.text, _code.text);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.body)),
      );

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    if (!_initialised) {
      _url.text = session.baseUrl;
      _initialised = true;
    }
    final message = _error ?? session.notice;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment(0, -1.1), radius: 1.1, colors: [Color(0xFFFFF1CC), C.bg], stops: [0, 0.65]),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(26, 32, 26, 28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: C.line),
                    boxShadow: const [BoxShadow(color: Color(0x1A192337), blurRadius: 60, offset: Offset(0, 24))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Connect this phone', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(_signIn ? 'Use the username and password\nyou chose when you first connected.' : 'Get a code in the web admin panel\nunder Devices.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: C.muted)),
                      const SizedBox(height: 24),
                      _label('Server address'),
                      TextField(
                        controller: _url,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        decoration: const InputDecoration(hintText: 'https://your-app.onrender.com'),
                      ),
                      const SizedBox(height: 14),
                      if (_signIn) ...[
                        _label('Username'),
                        TextField(controller: _user, autocorrect: false, enableSuggestions: false),
                        const SizedBox(height: 14),
                        _label('Password'),
                        PasswordField(controller: _pass, onSubmitted: _busy ? null : () => _submit(session)),
                      ] else ...[
                      _label('Pairing code'),
                      TextField(
                        controller: _code,
                        inputFormatters: [_CodeFormatter()],
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        enableSuggestions: false,
                        onSubmitted: (_) => _busy ? null : _submit(session),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 3),
                        decoration: const InputDecoration(hintText: 'XXXX-XXXX'),
                      ),
                      ],
                      if (message != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: C.red)),
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : () => _submit(session),
                        child: _busy
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: C.ink))
                            : Text(_signIn ? 'Sign in' : 'Connect'),
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          _signIn = !_signIn;
                          _error = null;
                        }),
                        child: Text(_signIn ? 'I have a pairing code' : 'Already set up? Sign in'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
