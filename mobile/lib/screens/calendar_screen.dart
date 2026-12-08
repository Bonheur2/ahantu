import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../plan.dart';
import '../session.dart';
import '../theme.dart';
import 'plan_sheet.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = dayOnly(DateTime.now());

  void _shift(int by) => setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    final plans = SessionScope.of(context).plans;
    final today = dayOnly(DateTime.now());
    final lead = DateTime(_month.year, _month.month, 1).weekday - 1; // Monday first
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final rows = ((lead + days) / 7).ceil();

    return ListenableBuilder(
      listenable: plans,
      builder: (context, _) {
        final items = plans.forDate(_selected);
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () => showAddPlan(context, plans, _selected),
            backgroundColor: C.yellow,
            foregroundColor: C.ink,
            child: const Icon(LucideIcons.plus),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                Row(children: [
                  Expanded(child: Text('${monthName(_month.month)} ${_month.year}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600))),
                  IconButton(onPressed: () => _shift(-1), icon: const Icon(LucideIcons.chevronLeft)),
                  IconButton(onPressed: () => _shift(1), icon: const Icon(LucideIcons.chevronRight)),
                ]),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
                  child: Column(children: [
                    Row(children: [
                      for (final w in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                        Expanded(child: Center(child: Text(w, style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)))),
                    ]),
                    const SizedBox(height: 6),
                    for (var r = 0; r < rows; r++)
                      Row(children: [
                        for (var c = 0; c < 7; c++)
                          Expanded(child: _cell(plans, r * 7 + c - lead + 1, days, today)),
                      ]),
                  ]),
                ),
                const SizedBox(height: 20),
                Text(prettyDate(_selected), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('Nothing planned for this day.', style: TextStyle(color: C.muted))))
                else
                  for (final p in items) PlanTile(item: p, plans: plans),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cell(PlanController plans, int day, int days, DateTime today) {
    if (day < 1 || day > days) return const SizedBox(height: 46);
    final d = DateTime(_month.year, _month.month, day);
    final sel = d == _selected;
    final isToday = d == today;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selected = d),
      child: Container(
        height: 46,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel ? C.yellow : null,
          borderRadius: BorderRadius.circular(12),
          border: isToday && !sel ? Border.all(color: C.amber, width: 1.5) : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day', style: TextStyle(fontSize: 14, fontWeight: sel || isToday ? FontWeight.w600 : FontWeight.w400)),
          const SizedBox(height: 3),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: !plans.hasPlans(d) ? Colors.transparent : plans.hasOpen(d) ? (sel ? C.ink : C.amber) : C.green,
            ),
          ),
        ]),
      ),
    );
  }
}
