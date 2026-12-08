import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../session.dart';
import '../theme.dart';
import '../tracker.dart';
import '../utils.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String? _problemText(TrackResult? p) => switch (p) {
        TrackResult.servicesOff => 'Turn on location services on this phone.',
        TrackResult.denied => 'Location permission is needed to share.',
        TrackResult.deniedForever => 'Location is blocked. Allow it in the phone settings.',
        _ => null,
      };

  Future<void> _toggle(BuildContext context, AppSession s, bool on) async {
    final result = await s.setTracking(on);
    if (!context.mounted || result == TrackResult.started) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_problemText(result) ?? 'Could not start sharing.')));
  }

  Future<void> _confirmUnlink(BuildContext context, AppSession s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect this phone?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        content: const Text('It stops sharing and is removed from the admin panel. Pair again with a new code to reconnect.', style: TextStyle(fontSize: 14, color: C.body)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: C.redDark, foregroundColor: Colors.white, shape: const RoundedRectangleBorder()),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (ok == true) await s.unlink();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final t = s.tracker;
    return ListenableBuilder(
      listenable: t,
      builder: (context, _) {
        final sharing = t.running;
        final problem = _problemText(t.problem);
        final status = sharing
            ? (t.lastSentAt == null ? 'Getting location...' : 'Last sent ${timeAgo(t.lastSentAt)}')
            : 'Sharing is off';
        return Scaffold(
          body: SafeArea(
            child: LayoutBuilder(builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 40),
                child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Row(children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: C.yellow, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(LucideIcons.mapPin, size: 20, color: C.ink),
                    ),
                    const SizedBox(width: 10),
                    const Text('Ahantu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ]),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: C.line),
                    ),
                    child: Column(children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(color: sharing ? C.greenBg : C.bg, shape: BoxShape.circle),
                        child: Icon(sharing ? LucideIcons.radio : LucideIcons.mapPinOff, size: 32, color: sharing ? C.green : C.muted),
                      ),
                      const SizedBox(height: 16),
                      Text(s.deviceName ?? 'This phone', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(status, style: const TextStyle(fontSize: 14, color: C.muted)),
                      if (t.lastError != null) ...[
                        const SizedBox(height: 8),
                        Text(t.lastError!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: C.red)),
                      ],
                      const SizedBox(height: 18),
                      const Divider(height: 1),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Share location', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                        value: sharing,
                        onChanged: (v) => _toggle(context, s, v),
                      ),
                    ]),
                  ),
                  if (problem != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(problem, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: C.red)),
                    ),
                  if (t.approximate)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: Text(
                        'Location is off on this phone. Only your approximate area is shared. Turn location on for exact sharing.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: C.amber),
                      ),
                    ),
                  if (sharing && !t.hasAlways)
                    const Padding(
                      padding: EdgeInsets.only(top: 14),
                      child: Text(
                        'Set location to "Always allow" in the phone settings so sharing continues in the background.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: C.muted),
                      ),
                    ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: () => _confirmUnlink(context, s),
                    icon: const Icon(LucideIcons.unlink, size: 16),
                    label: const Text('Disconnect this phone'),
                  ),
                ],
              ),
            ),
              ),
            )),
          ),
        );
      },
    );
  }
}
