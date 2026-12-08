import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'cloud.dart';
import 'local_db.dart';
import 'session.dart';

class ChatMessage {
  ChatMessage({required this.id, required this.serverId, required this.fromMe, required this.body, required this.at, this.imageUrl});
  final String? imageUrl;
  final int id;
  final int? serverId; // null while waiting to be delivered
  final bool fromMe;
  final String body;
  final DateTime at;
}

/// Chat with the admin. The server is the source of truth; SQLite keeps a local copy so the
/// history shows instantly and offline, and messages typed offline are sent later.
class ChatController extends ChangeNotifier {
  ChatController(this.session);

  final AppSession session;
  final _db = LocalDb.instance;

  List<ChatMessage> messages = [];
  bool open = false; // chat tab is on screen
  int _readUpTo = 0;
  bool _busy = false;
  Timer? _timer;

  int get unread => open ? 0 : messages.where((m) => !m.fromMe && (m.serverId ?? 0) > _readUpTo).length;

  Future<void> start() async {
    await _reload();
    _readUpTo = messages.where((m) => !m.fromMe).fold(0, (a, m) => (m.serverId ?? 0) > a ? m.serverId! : a);
    notifyListeners();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => sync());
    unawaited(sync());
  }

  Future<void> stop({bool wipe = false}) async {
    _timer?.cancel();
    _timer = null;
    if (wipe) await _db.clearChat();
    messages = [];
    _readUpTo = 0;
    notifyListeners();
  }

  void setOpen(bool v) {
    open = v;
    if (v) {
      _readUpTo = messages.fold(_readUpTo, (a, m) => (m.serverId ?? 0) > a ? m.serverId! : a);
    }
    notifyListeners();
  }

  Future<void> _reload() async {
    final rows = await _db.messages();
    messages = [
      for (final r in rows)
        ChatMessage(
          id: r['id'] as int,
          serverId: r['server_id'] as int?,
          fromMe: r['sender'] == 'device',
          body: r['body'] as String,
          imageUrl: r['image_url'] as String?,
          at: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
        ),
    ];
  }

  Future<void> send(String text) async {
    final body = text.trim();
    if (body.isEmpty) return;
    await _db.addPending(body);
    await _reload();
    notifyListeners();
    await sync();
  }

  /// Uploads the photo straight to Cloudinary (signed by our server), then sends its link.
  /// Needs a connection; throws ApiException with a readable message otherwise.
  Future<void> sendImage(String path) async {
    final token = session.deviceToken;
    if (token == null) return;
    final url = await uploadImage(session.api, token, path);
    await _db.addPending('', url);
    await _reload();
    notifyListeners();
    await sync();
  }

  /// Pushes anything still pending, then pulls new messages from the admin.
  Future<void> sync() async {
    final token = session.deviceToken;
    if (token == null || _busy) return;
    _busy = true;
    try {
      for (final m in messages.where((m) => m.serverId == null && m.fromMe)) {
        final sent = await session.api.sendMessage(token, m.body, imageUrl: m.imageUrl);
        await _db.markSent(m.id, sent.id);
      }
      final fresh = await session.api.fetchMessages(token, await _db.lastServerId());
      for (final m in fresh) {
        await _db.addServerMessage(m.id, m.sender, m.body, m.at, m.imageUrl);
      }
      try {
        await session.plans.pullFromAdmin(session.api, token);
      } on ApiException catch (e) {
        if (e.status == 410) throw ApiGone();
      }
      await _reload();
      if (open) setOpen(true);
      notifyListeners();
    } on Object catch (e) {
      if (e is ApiGone) await session.deviceRemoved();
      // Offline or server error: keep what we have and try again on the next tick.
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
