import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../plan.dart';
import '../session.dart';
import '../theme.dart';
import 'plan_sheet.dart';

/// Daily routine: plan today, review yesterday, see the next reminder.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _yesterday = false;

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final plans = s.plans;
    return ListenableBuilder(
      listenable: Listenable.merge([plans, s]),
      builder: (context, _) {
        final today = dayOnly(DateTime.now());
        final yest = today.subtract(const Duration(days: 1));
        final day = _yesterday ? yest : today;
        final items = plans.forDate(day);
        final done = items.where((p) => p.done).length;
        final open = plans.forDate(yest).where((p) => !p.done).length;
        final next = plans.nextReminder;
        final name = s.profileName.isEmpty ? null : s.profileName.split(' ').first;

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showAddPlan(context, plans, day),
            backgroundColor: C.yellow,
            foregroundColor: C.ink,
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(_yesterday ? 'Add to yesterday' : 'Add task', style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
              children: [
                Text(name == null ? _greeting() : '${_greeting()}, $name', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(prettyDate(today), style: const TextStyle(fontSize: 14, color: C.muted)),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: C.dark, borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    SizedBox(
                      width: 62,
                      height: 62,
                      child: Stack(alignment: Alignment.center, children: [
                        CircularProgressIndicator(
                          value: items.isEmpty ? 0 : done / items.length,
                          strokeWidth: 6,
                          backgroundColor: Colors.white24,
                          color: C.yellow,
                          strokeCap: StrokeCap.round,
                        ),
                        Text(items.isEmpty ? '-' : '${(done * 100 / items.length).round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_yesterday ? 'Yesterday' : 'Today', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text(
                          items.isEmpty ? 'Nothing planned yet' : '$done of ${items.length} done',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                      ]),
                    ),
                  ]),
                ),
                if (next != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: C.amberBg, borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      const Icon(LucideIcons.bellRing, size: 18, color: C.amber),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Next: ${next.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                      Text(
                        next.date == dateKey(today) ? next.time!.format(context) : '${parseKey(next.date).day}/${parseKey(next.date).month} ${next.time!.format(context)}',
                        style: const TextStyle(fontSize: 12, color: C.amber, fontWeight: FontWeight.w600),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height: 18),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    backgroundColor: Colors.white,
                    selectedBackgroundColor: C.yellow,
                    selectedForegroundColor: C.ink,
                    minimumSize: const Size(0, 42),
                  ),
                  segments: const [
                    ButtonSegment(value: false, label: Text('Today')),
                    ButtonSegment(value: true, label: Text('Yesterday')),
                  ],
                  selected: {_yesterday},
                  onSelectionChanged: (v) => setState(() => _yesterday = v.first),
                ),
                const SizedBox(height: 14),
                if (!_yesterday && open > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final n = await plans.carryOver(yest, today);
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Moved $n unfinished task${n == 1 ? '' : 's'} to today.')));
                      },
                      icon: const Icon(LucideIcons.arrowRightToLine, size: 16),
                      label: Text('Carry over $open unfinished from yesterday'),
                    ),
                  ),
                if (items.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    alignment: Alignment.center,
                    child: Column(children: [
                      Icon(_yesterday ? LucideIcons.history : LucideIcons.sunrise, size: 36, color: C.muted),
                      const SizedBox(height: 10),
                      Text(
                        _yesterday ? 'Nothing was planned yesterday.' : 'Plan your day.\nTap "Add task" to start.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: C.muted, height: 1.4),
                      ),
                    ]),
                  )
                else
                  for (final p in items) PlanTile(item: p, plans: plans),
              ],
            ),
          ),
        );
      },
    );
  }
}
