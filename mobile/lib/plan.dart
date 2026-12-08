import 'package:flutter/material.dart';

import 'api.dart';
import 'local_db.dart';
import 'reminders.dart';

String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseKey(String k) => DateTime.parse(k);
DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

enum Repeat { once, daily, weekdays, weekly }

class PlanItem {
  PlanItem({required this.id, required this.date, required this.title, required this.done, this.timeMin, required this.remind, this.serverId, this.repeatId});
  final int? repeatId;
  final int? serverId; // set when the admin assigned this task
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
  int _lastServerTask = 0;
  Future<void> Function(int serverId, bool done)? pushDone;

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
          serverId: r['server_id'] as int?,
          repeatId: r['repeat_id'] as int?,
        ),
    ];
    _lastServerTask = all.fold(0, (a, p) => (p.serverId ?? 0) > a ? p.serverId! : a);
    notifyListeners();
  }

  /// Consecutive days (ending today, or yesterday if today is not finished yet) with every task done.
  int get streak {
    var d = dayOnly(DateTime.now());
    bool ok(DateTime x) {
      final items = forDate(x);
      return items.isNotEmpty && items.every((p) => p.done);
    }
    if (!ok(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (ok(d)) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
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

  Future<void> add(DateTime date, String title, {TimeOfDay? time, bool remind = false, Repeat repeat = Repeat.once}) async {
    final t = title.trim();
    if (t.isEmpty) return;
    if (repeat != Repeat.once) {
      final mask = switch (repeat) {
        Repeat.daily => 127,
        Repeat.weekdays => 31,
        _ => 1 << (date.weekday - 1),
      };
      await _db.addRepeat(t, time == null ? null : time.hour * 60 + time.minute, remind && time != null, mask, dateKey(date.subtract(const Duration(days: 1))));
      await ensureRepeats();
      await rescheduleAll();
      return;
    }
    final id = await _db.addPlan(dateKey(date), t, time == null ? null : time.hour * 60 + time.minute, remind && time != null);
    await load();
    await Reminders.instance.schedule(all.firstWhere((p) => p.id == id));
  }

  Future<void> toggle(PlanItem p) async {
    await _db.setPlanDone(p.id, !p.done);
    if (p.serverId != null) pushDone?.call(p.serverId!, !p.done).catchError((_) {});
    await load();
    await Reminders.instance.schedule(all.firstWhere((x) => x.id == p.id));
  }

  Future<void> remove(PlanItem p, {bool allFuture = false}) async {
    if (allFuture && p.repeatId != null) {
      for (final id in await _db.deleteRepeat(p.repeatId!, p.date)) {
        await Reminders.instance.cancel(id);
      }
    } else {
      await _db.deletePlan(p.id);
      await Reminders.instance.cancel(p.id);
    }
    await load();
  }

  /// Creates the next two weeks of occurrences for every repeating task (each date only once,
  /// so an occurrence you deleted stays deleted).
  Future<void> ensureRepeats() async {
    final horizon = dayOnly(DateTime.now()).add(const Duration(days: 14));
    for (final r in await _db.repeats()) {
      var d = parseKey(r['gen_until'] as String).add(const Duration(days: 1));
      final mask = r['weekdays'] as int;
      while (!d.isAfter(horizon)) {
        if (mask & (1 << (d.weekday - 1)) != 0) {
          await _db.addRepeatPlan(r['id'] as int, dateKey(d), r['title'] as String, r['time_min'] as int?, (r['remind'] as int) == 1);
        }
        d = d.add(const Duration(days: 1));
      }
      await _db.setRepeatGen(r['id'] as int, dateKey(horizon));
    }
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

  /// Pulls tasks the admin assigned and adds them to the plan (each one only once).
  Future<void> pullFromAdmin(ApiClient api, String token) async {
    final fresh = await api.fetchTasks(token, _lastServerTask);
    var changed = false;
    for (final t in fresh) {
      final id = (t['id'] as num).toInt();
      if (id > _lastServerTask) _lastServerTask = id;
      if (await _db.hasServerPlan(id)) continue;
      final time = t['time'] as String?;
      final min = time == null ? null : int.parse(time.substring(0, 2)) * 60 + int.parse(time.substring(3, 5));
      await _db.addServerPlan(id, t['date'] as String, t['title'] as String, min, t['remind'] == true, t['done'] == true);
      changed = true;
    }
    if (!changed) return;
    await load();
    await rescheduleAll();
  }

  /// Re-registers reminders after an app start (they survive reboots, but this keeps them in step).
  Future<void> rescheduleAll() async {
    for (final p in all) {
      await Reminders.instance.schedule(p);
    }
  }
}
