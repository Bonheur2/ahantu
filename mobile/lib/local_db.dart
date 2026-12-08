import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// On-phone SQLite storage for the chat history (so it works offline) and the notepad.
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get db async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'ahantu.db'),
        version: 3,
        onUpgrade: (d, from, _) async {
          if (from < 2) await _createPlans(d);
          if (from < 3) await d.execute('alter table plans add column server_id integer');
        },
        onCreate: (d, _) async {
          await _createPlans(d);
          await d.execute('''
            create table messages (
              id integer primary key autoincrement,
              server_id integer unique,
              sender text not null,
              body text not null,
              created_at integer not null
            )''');
          await d.execute('''
            create table notes (
              id integer primary key autoincrement,
              title text not null default '',
              body text not null default '',
              updated_at integer not null
            )''');
        },
      );

  static Future<void> _createPlans(Database d) => d.execute('''
    create table if not exists plans (
      id integer primary key autoincrement,
      date text not null,
      title text not null,
      done integer not null default 0,
      time_min integer,
      remind integer not null default 0,
      created_at integer not null,
      server_id integer
    )''');

  // ---- daily plan / calendar / reminders ----
  Future<List<Map<String, Object?>>> plans() async =>
      (await db).query('plans', orderBy: 'date, coalesce(time_min, 99999), id');

  Future<int> addPlan(String date, String title, int? timeMin, bool remind) async => (await db).insert('plans', {
        'date': date,
        'title': title,
        'time_min': timeMin,
        'remind': remind ? 1 : 0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

  Future<bool> hasServerPlan(int serverId) async =>
      (await (await db).query('plans', columns: ['id'], where: 'server_id = ?', whereArgs: [serverId])).isNotEmpty;

  Future<int> addServerPlan(int serverId, String date, String title, int? timeMin, bool remind, bool done) async =>
      (await db).insert('plans', {
        'date': date,
        'title': title,
        'time_min': timeMin,
        'remind': remind ? 1 : 0,
        'done': done ? 1 : 0,
        'server_id': serverId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

  Future<void> setPlanDone(int id, bool done) async =>
      (await db).update('plans', {'done': done ? 1 : 0}, where: 'id = ?', whereArgs: [id]);

  Future<void> movePlan(int id, String date) async =>
      (await db).update('plans', {'date': date, 'done': 0}, where: 'id = ?', whereArgs: [id]);

  Future<void> deletePlan(int id) async => (await db).delete('plans', where: 'id = ?', whereArgs: [id]);

  // ---- chat ----
  Future<List<Map<String, Object?>>> messages() async =>
      (await db).query('messages', orderBy: 'created_at, id');

  Future<int> lastServerId() async {
    final r = await (await db).rawQuery('select max(server_id) m from messages');
    return (r.first['m'] as int?) ?? 0;
  }

  Future<void> addServerMessage(int serverId, String sender, String body, DateTime at) async =>
      (await db).insert(
        'messages',
        {'server_id': serverId, 'sender': sender, 'body': body, 'created_at': at.millisecondsSinceEpoch},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

  /// A message typed on the phone, not yet accepted by the server (server_id is null).
  Future<int> addPending(String body) async => (await db).insert(
        'messages',
        {'sender': 'device', 'body': body, 'created_at': DateTime.now().millisecondsSinceEpoch},
      );

  Future<void> markSent(int localId, int serverId) async {
    final d = await db;
    try {
      await d.update('messages', {'server_id': serverId}, where: 'id = ?', whereArgs: [localId]);
    } on DatabaseException {
      await d.delete('messages', where: 'id = ?', whereArgs: [localId]); // already synced from the server
    }
  }

  Future<void> clearChat() async => (await db).delete('messages');

  // ---- notes ----
  Future<List<Map<String, Object?>>> notes() async =>
      (await db).query('notes', orderBy: 'updated_at desc');

  Future<int> saveNote(int? id, String title, String body) async {
    final d = await db;
    final row = {'title': title, 'body': body, 'updated_at': DateTime.now().millisecondsSinceEpoch};
    if (id == null) return d.insert('notes', row);
    await d.update('notes', row, where: 'id = ?', whereArgs: [id]);
    return id;
  }

  Future<void> deleteNote(int id) async => (await db).delete('notes', where: 'id = ?', whereArgs: [id]);
}
