import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../reminders.dart';
import '../session.dart';
import '../theme.dart';
import '../tracker.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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

  Future<void> _editName(BuildContext context, AppSession s) async {
    final c = TextEditingController(text: s.profileName);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your name', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        content: TextField(controller: c, autofocus: true, maxLength: 40, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(hintText: 'Name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(style: FilledButton.styleFrom(shape: const RoundedRectangleBorder()), onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) await s.setProfileName(c.text);
    c.dispose();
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

  Widget _card(List<Widget> children) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
        child: Column(children: children),
      );

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final t = s.tracker;
    return ListenableBuilder(
      listenable: Listenable.merge([s, t]),
      builder: (context, _) {
        final shownName = s.profileName.isEmpty ? (s.deviceName ?? 'You') : s.profileName;
        final problem = _problemText(t.problem);
        final status = t.running
            ? (t.approximate ? 'Approximate area only' : t.lastSentAt == null ? 'Getting location...' : 'Exact location shared')
            : 'Sharing is off';
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Column(children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: C.yellow,
                      child: Text(shownName.isEmpty ? '?' : shownName.characters.first.toUpperCase(), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: C.ink)),
                    ),
                    const SizedBox(height: 12),
                    Text(shownName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                    if (s.deviceName != null) Text('Device: ${s.deviceName}', style: const TextStyle(fontSize: 13, color: C.muted)),
                    TextButton.icon(onPressed: () => _editName(context, s), icon: const Icon(LucideIcons.pencil, size: 14), label: const Text('Edit name')),
                  ]),
                ),
                const SizedBox(height: 12),
                _card([
                  SwitchListTile(
                    secondary: Icon(t.running ? LucideIcons.radio : LucideIcons.mapPinOff, color: t.running ? C.green : C.muted),
                    title: const Text('Share location with admin', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    subtitle: Text(status, style: TextStyle(fontSize: 12, color: t.approximate ? C.amber : C.muted)),
                    value: t.running,
                    onChanged: (v) => _toggle(context, s, v),
                  ),
                  if (problem != null || t.lastError != null || t.approximate || (t.running && !t.hasAlways)) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        problem ??
                            t.lastError ??
                            (t.approximate
                                ? 'Location is off on this phone, so only your approximate area is shared. Turn location on for exact sharing.'
                                : 'Set location to "Always allow" in the phone settings so sharing continues in the background.'),
                        style: TextStyle(fontSize: 12, color: (problem ?? t.lastError) != null ? C.red : C.muted, height: 1.4),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 12),
                _card([
                  ListTile(
                    leading: const Icon(LucideIcons.bell),
                    title: const Text('Allow reminder notifications', style: TextStyle(fontSize: 15)),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () async {
                      final ok = await Reminders.instance.requestPermission();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Reminders are allowed.' : 'Notifications are blocked. Allow them in the phone settings.')));
                      }
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(LucideIcons.server),
                    title: const Text('Server', style: TextStyle(fontSize: 15)),
                    subtitle: Text(s.baseUrl, style: const TextStyle(fontSize: 12)),
                  ),
                ]),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () => _confirmUnlink(context, s),
                  icon: const Icon(LucideIcons.unlink, size: 16),
                  label: const Text('Disconnect this phone'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
