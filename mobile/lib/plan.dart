import 'package:flutter/material.dart';

import 'local_db.dart';
import 'reminders.dart';

String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseKey(String k) => DateTime.parse(k);
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class PlanItem {
  PlanItem({required this.id, required this.date, required this.title, required this.done, this.timeMin, required this.remind});
  final int id;
  final String date;
  final String title;
  final bool done;
  final int? timeMin; // minutes after midnight
  final bool remind;

  TimeOfDay? get time => timeMin == null ? null : TimeOfDay(hour: timeMin! ~/ 60, minute: timeMin! % 60);

  DateTime? get reminderAt {
    if (!remind || timeMin == null) return null;
    final d = parseKey(date);
    return DateTime(d.year, d.month, d.day, timeMin! ~/ 60, timeMin! % 60);
  }
}

/// Daily plan, calendar and reminders share one list of items, stored in SQLite.
class PlanController extends ChangeNotifier {
  final _db = LocalDb.instance;
  List<PlanItem> all = [];

  Future<void> load() async {
    final rows = await _db.plans();
    all = [
      for (final r in rows)
        PlanItem(
          id: r['id'] as int,
          date: r['date'] as String,
          title: r['title'] as String,
          done: (r['done'] as int) == 1,
          timeMin: r['time_min'] as int?,
          remind: (r['remind'] as int) == 1,
        ),
    ];
    notifyListeners();
  }

  List<PlanItem> forDate(DateTime d) => all.where((p) => p.date == dateKey(d)).toList();
  bool hasPlans(DateTime d) => all.any((p) => p.date == dateKey(d));
  bool hasOpen(DateTime d) => all.any((p) => p.date == dateKey(d) && !p.done);

  /// Next reminder that has not fired yet.
  PlanItem? get nextReminder {
    final now = DateTime.now();
    final up = all.where((p) => !p.done && p.reminderAt != null && p.reminderAt!.isAfter(now)).toList()
      ..sort((a, b) => a.reminderAt!.compareTo(b.reminderAt!));
    return up.isEmpty ? null : up.first;
  }

  Future<void> add(DateTime date, String title, {TimeOfDay? time, bool remind = false}) async {
    final t = title.trim();
    if (t.isEmpty) return;
    final id = await _db.addPlan(dateKey(date), t, time == null ? null : time.hour * 60 + time.minute, remind && time != null);
    await load();
    await Reminders.instance.schedule(all.firstWhere((p) => p.id == id));
  }

  Future<void> toggle(PlanItem p) async {
    await _db.setPlanDone(p.id, !p.done);
    await load();
    await Reminders.instance.schedule(all.firstWhere((x) => x.id == p.id));
  }

  Future<void> remove(PlanItem p) async {
    await _db.deletePlan(p.id);
    await Reminders.instance.cancel(p.id);
    await load();
  }

  /// Moves everything not finished on [from] over to [to].
  Future<int> carryOver(DateTime from, DateTime to) async {
    final open = forDate(from).where((p) => !p.done).toList();
    for (final p in open) {
      await _db.movePlan(p.id, dateKey(to));
    }
    await load();
    for (final p in open) {
      await Reminders.instance.schedule(all.firstWhere((x) => x.id == p.id));
    }
    return open.length;
  }

  /// Re-registers reminders after an app start (they survive reboots, but this keeps them in step).
  Future<void> rescheduleAll() async {
    for (final p in all) {
      await Reminders.instance.schedule(p);
    }
  }
}
