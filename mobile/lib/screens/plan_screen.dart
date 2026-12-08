import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../plan.dart';
import '../session.dart';
import '../theme.dart';
import 'plan_sheet.dart';

/// One screen for the daily routine and the calendar: pick a day from the week strip
/// (or expand it to the full month), then plan, tick off and review that day.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  DateTime _selected = dayOnly(DateTime.now());
  bool _month = false;

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening';
  }

  String _label(DateTime d, DateTime today) {
    final diff = d.difference(today).inDays;
    return diff == 0 ? 'Today' : diff == -1 ? 'Yesterday' : diff == 1 ? 'Tomorrow' : prettyDate(d);
  }

  void _go(DateTime d) => setState(() => _selected = dayOnly(d));

  DateTime get _weekStart => _selected.subtract(Duration(days: _selected.weekday - 1));

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final plans = s.plans;
    return ListenableBuilder(
      listenable: Listenable.merge([plans, s]),
      builder: (context, _) {
        final today = dayOnly(DateTime.now());
        final yest = today.subtract(const Duration(days: 1));
        final isToday = _selected == today;
        final items = plans.forDate(_selected);
        final done = items.where((p) => p.done).length;
        final openYesterday = plans.forDate(yest).where((p) => !p.done).length;
        final next = isToday ? plans.nextReminder : null;
        final name = s.profileName.isEmpty ? null : s.profileName.split(' ').first;

        return Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => showAddPlan(context, plans, _selected),
            backgroundColor: C.yellow,
            foregroundColor: C.ink,
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(isToday ? 'Add task' : 'Add to ${_label(_selected, today).toLowerCase()}', style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name == null ? _greeting() : '${_greeting()}, $name', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600)),
                        Text('${monthName(_selected.month)} ${_selected.year}', style: const TextStyle(fontSize: 13, color: C.muted)),
                      ]),
                    ),
                    if (!isToday) TextButton(onPressed: () => _go(today), child: const Text('Today')),
                    IconButton.filledTonal(
                      onPressed: () => setState(() => _month = !_month),
                      style: IconButton.styleFrom(backgroundColor: _month ? C.yellow : Colors.white, foregroundColor: C.ink, side: const BorderSide(color: C.line)),
                      icon: Icon(_month ? LucideIcons.chevronUp : LucideIcons.calendarDays, size: 18),
                      tooltip: _month ? 'Show week' : 'Show month',
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: C.line)),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: _month ? _monthGrid(plans, today) : _weekStrip(plans, today),
                  ),
                ),
                const SizedBox(height: 16),
                if (isToday) ...[_mood(s), const SizedBox(height: 12)],
                _progress(plans, items.length, done, _label(_selected, today)),
                if (next != null) ...[
                  const SizedBox(height: 10),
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
                if (isToday && openYesterday > 0) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final n = await plans.carryOver(yest, today);
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Moved $n unfinished task${n == 1 ? '' : 's'} to today.')));
                    },
                    icon: const Icon(LucideIcons.arrowRightToLine, size: 16),
                    label: Text('Carry over $openYesterday unfinished from yesterday'),
                  ),
                ],
                const SizedBox(height: 16),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(children: [
                      Icon(_selected.isBefore(today) ? LucideIcons.history : LucideIcons.sunrise, size: 36, color: C.muted),
                      const SizedBox(height: 10),
                      Text(
                        _selected.isBefore(today) ? 'Nothing was planned this day.' : 'Nothing planned yet.\nTap "Add" to start.',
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

  static const _faces = ['😞', '😕', '😐', '🙂', '😄'];

  Widget _mood(AppSession s) {
    final m = s.moodToday;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
      child: Row(children: [
        Expanded(
          child: Text(m == null ? 'How are you feeling today?' : 'Today you feel ${const ['very low', 'low', 'okay', 'good', 'great'][m - 1]}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ),
        for (var i = 0; i < 5; i++)
          GestureDetector(
            onTap: () => s.setMood(i + 1),
            child: Container(
              width: 38,
              height: 38,
              margin: const EdgeInsets.only(left: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: m == i + 1 ? C.yellow : Colors.transparent),
              child: Text(_faces[i], style: TextStyle(fontSize: m == i + 1 ? 24 : 20)),
            ),
          ),
      ]),
    );
  }

  Widget _progress(PlanController plans, int total, int done, String label) {
    final streak = plans.streak;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: C.dark, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        SizedBox(
          width: 60,
          height: 60,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: CircularProgressIndicator(value: total == 0 ? 0 : done / total, strokeWidth: 6, backgroundColor: Colors.white24, color: C.yellow, strokeCap: StrokeCap.round),
            ),
            Text(total == 0 ? '-' : '${(done * 100 / total).round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 2),
            Text(total == 0 ? 'Nothing planned' : '$done of $total done', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          ]),
        ),
        if (streak > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(10)),
            child: Column(children: [
              Text('$streak', style: const TextStyle(color: C.yellow, fontSize: 18, fontWeight: FontWeight.w700)),
              const Text('day streak', style: TextStyle(color: Colors.white70, fontSize: 10)),
            ]),
          ),
      ]),
    );
  }

  Widget _weekStrip(PlanController plans, DateTime today) {
    final start = _weekStart;
    return Row(children: [
      IconButton(onPressed: () => _go(_selected.subtract(const Duration(days: 7))), icon: const Icon(LucideIcons.chevronLeft, size: 18), visualDensity: VisualDensity.compact),
      for (var i = 0; i < 7; i++) Expanded(child: _dayCell(plans, start.add(Duration(days: i)), today, showWeekday: true)),
      IconButton(onPressed: () => _go(_selected.add(const Duration(days: 7))), icon: const Icon(LucideIcons.chevronRight, size: 18), visualDensity: VisualDensity.compact),
    ]);
  }

  Widget _monthGrid(PlanController plans, DateTime today) {
    final first = DateTime(_selected.year, _selected.month, 1);
    final lead = first.weekday - 1;
    final days = DateUtils.getDaysInMonth(first.year, first.month);
    final rows = ((lead + days) / 7).ceil();
    return Column(children: [
      Row(children: [
        IconButton(onPressed: () => _go(DateTime(first.year, first.month - 1, 1)), icon: const Icon(LucideIcons.chevronLeft, size: 18)),
        Expanded(child: Center(child: Text('${monthName(first.month)} ${first.year}', style: const TextStyle(fontWeight: FontWeight.w600)))),
        IconButton(onPressed: () => _go(DateTime(first.year, first.month + 1, 1)), icon: const Icon(LucideIcons.chevronRight, size: 18)),
      ]),
      Row(children: [
        for (final w in ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Expanded(child: Center(child: Text(w, style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)))),
      ]),
      const SizedBox(height: 4),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(
              child: () {
                final day = r * 7 + c - lead + 1;
                if (day < 1 || day > days) return const SizedBox(height: 50);
                return _dayCell(plans, DateTime(first.year, first.month, day), today);
              }(),
            ),
        ]),
    ]);
  }

  Widget _dayCell(PlanController plans, DateTime d, DateTime today, {bool showWeekday = false}) {
    final sel = d == _selected;
    final isToday = d == today;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _go(d),
      child: Container(
        height: showWeekday ? 64 : 50,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel ? C.yellow : null,
          borderRadius: BorderRadius.circular(14),
          border: isToday && !sel ? Border.all(color: C.amber, width: 1.5) : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (showWeekday) Text(weekdays[d.weekday - 1].substring(0, 3), style: TextStyle(fontSize: 10, color: sel ? C.ink : C.muted)),
          Text('${d.day}', style: TextStyle(fontSize: 15, fontWeight: sel || isToday ? FontWeight.w600 : FontWeight.w400)),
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
