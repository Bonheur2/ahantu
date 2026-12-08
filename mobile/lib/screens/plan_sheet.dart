import 'package:flutter/material.dart';

import '../plan.dart';
import '../reminders.dart';
import '../theme.dart';

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
String monthName(int m) => _months[m - 1];
String prettyDate(DateTime d) => '${weekdays[d.weekday - 1]}, ${d.day} ${monthName(d.month)}';

/// Bottom sheet to add one plan item (and optionally a reminder) on [date].
Future<void> showAddPlan(BuildContext context, PlanController plans, DateTime date) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _AddPlan(plans: plans, date: date),
  );
}

class _AddPlan extends StatefulWidget {
  const _AddPlan({required this.plans, required this.date});
  final PlanController plans;
  final DateTime date;

  @override
  State<_AddPlan> createState() => _AddPlanState();
}

class _AddPlanState extends State<_AddPlan> {
  final _title = TextEditingController();
  TimeOfDay? _time;
  bool _remind = false;
  Repeat _repeat = Repeat.once;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time ?? TimeOfDay.now());
    if (t != null) setState(() => _time = t);
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    if (_remind && _time != null) await Reminders.instance.requestPermission();
    await widget.plans.add(widget.date, _title.text, time: _time, remind: _remind, repeat: _repeat);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        Text('Add to ${prettyDate(widget.date)}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        TextField(
          controller: _title,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'What do you need to do?'),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickTime,
              icon: const Icon(Icons.schedule, size: 18),
              label: Text(_time == null ? 'Set a time' : _time!.format(context)),
            ),
          ),
          if (_time != null) IconButton(onPressed: () => setState(() { _time = null; _remind = false; }), icon: const Icon(Icons.close, size: 18)),
        ]),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Remind me', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          subtitle: Text(_time == null ? 'Pick a time first' : 'Notification at ${_time!.format(context)}', style: const TextStyle(fontSize: 12)),
          value: _remind,
          onChanged: _time == null ? null : (v) => setState(() => _remind = v),
        ),
        const SizedBox(height: 4),
        Wrap(spacing: 8, children: [
          for (final (r, label) in [(Repeat.once, 'Once'), (Repeat.daily, 'Every day'), (Repeat.weekdays, 'Mon-Fri'), (Repeat.weekly, 'Every week')])
            ChoiceChip(
              label: Text(label),
              selected: _repeat == r,
              selectedColor: C.yellow,
              onSelected: (_) => setState(() => _repeat = r),
            ),
        ]),
        const SizedBox(height: 14),
        FilledButton(onPressed: _save, child: const Text('Add')),
      ]),
    );
  }
}

/// One checklist row, shared by Home and Calendar.
class PlanTile extends StatelessWidget {
  const PlanTile({super.key, required this.item, required this.plans});
  final PlanItem item;
  final PlanController plans;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey('plan-${item.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        if (item.repeatId == null) {
          await plans.remove(item);
          return false; // the list rebuilds without it
        }
        final choice = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete repeating task', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            content: Text('"${item.title}" repeats. What should be deleted?', style: const TextStyle(fontSize: 14, color: C.body)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(ctx, 'one'), child: const Text('Only this day')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.redDark, foregroundColor: Colors.white, shape: const RoundedRectangleBorder()),
                onPressed: () => Navigator.pop(ctx, 'all'),
                child: const Text('This and future'),
              ),
            ],
          ),
        );
        if (choice != null) await plans.remove(item, allFuture: choice == 'all');
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: C.redBg, borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.delete_outline, color: C.redDark),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => plans.toggle(item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: item.done ? C.green : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: item.done ? C.green : const Color(0xFFC5CCDA), width: 2),
                ),
                child: item.done ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.title,
                  style: TextStyle(fontSize: 15, color: item.done ? C.muted : C.ink, decoration: item.done ? TextDecoration.lineThrough : null),
                ),
              ),
              if (item.repeatId != null) const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.repeat, size: 15, color: C.muted)),
              if (item.serverId != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(color: C.blueBg, borderRadius: BorderRadius.circular(8)),
                  child: const Text('From admin', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: C.blue)),
                ),
              ],
              if (item.time != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: C.amberBg, borderRadius: BorderRadius.circular(8)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (item.remind) const Padding(padding: EdgeInsets.only(right: 3), child: Icon(Icons.notifications_active, size: 12, color: C.amber)),
                    Text(item.time!.format(context), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: C.amber)),
                  ]),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
