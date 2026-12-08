import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// On-phone SQLite storage for the chat history (so it works offline) and the notepad.
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get db async => _db ??= await openDatabase(
        p.join(await getDatabasesPath(), 'ahantu.db'),
        version: 1,
        onCreate: (d, _) async {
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
