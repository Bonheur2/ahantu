import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

String normalizeBaseUrl(String raw) {
  var s = raw.trim();
  if (s.isEmpty) return s;
  if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(s)) s = 'https://$s';
  return s.replaceAll(RegExp(r'/+$'), '');
}

/// Keeps only the code characters, upper-cased: "abcd-2345 " -> "ABCD2345".
String normalizeCode(String raw) => raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

class ClaimResult {
  ClaimResult({required this.deviceToken, required this.deviceId, required this.deviceName});
  final String deviceToken;
  final int deviceId;
  final String deviceName;
}

class ApiGone implements Exception {}

class ServerMessage {
  ServerMessage({required this.id, required this.sender, required this.body, required this.at, this.imageUrl});
  final String? imageUrl;
  final int id;
  final String sender;
  final String body;
  final DateTime at;

  factory ServerMessage.fromJson(Map<String, dynamic> j) => ServerMessage(
        id: (j['id'] as num).toInt(),
        sender: j['sender'] as String,
        body: j['body'] as String,
        imageUrl: j['imageUrl'] as String?,
        at: DateTime.parse(j['at'] as String).toLocal(),
      );
}

/// The phone only talks to three public endpoints: claim, location upload and unlink.
class ApiClient {
  ApiClient(this.baseUrl);

  final String baseUrl;

  Future<Map<String, dynamic>> _request(String method, String path, {Object? body}) async {
    try {
      final req = http.Request(method, Uri.parse('$baseUrl$path'))..headers['Content-Type'] = 'application/json';
      if (body != null) req.body = jsonEncode(body);
      final streamed = await req.send().timeout(const Duration(seconds: 20));
      final res = await http.Response.fromStream(streamed);

      var data = <String, dynamic>{};
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}

      if (res.statusCode >= 400) {
        throw ApiException(
          (data['error'] as String?) ?? 'Request failed (${res.statusCode}).',
          status: res.statusCode,
        );
      }
      return data;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('The server took too long to respond.');
    } on FormatException {
      throw ApiException('That server address is not valid.');
    } catch (_) {
      throw ApiException('Cannot reach the server. Check the address and your connection.');
    }
  }

  /// Trades the one-time pairing code (from the web admin panel) for this phone's secret token.
  Future<ClaimResult> claim(String code, {required String platform, required String model}) async {
    final data = await _request('POST', '/api/device/claim', body: {'code': code, 'platform': platform, 'model': model});
    final device = data['device'] as Map<String, dynamic>;
    return ClaimResult(
      deviceToken: data['deviceToken'] as String,
      deviceId: (device['id'] as num).toInt(),
      deviceName: device['name'] as String,
    );
  }

  Future<void> postLocation(String deviceToken, Map<String, Object?> body) =>
      _request('POST', '/api/device/$deviceToken/location', body: body);

  Future<void> unlink(String deviceToken) => _request('DELETE', '/api/device/$deviceToken');

  Future<Map<String, dynamic>> signUpload(String deviceToken) => _request('POST', '/api/device/$deviceToken/upload-sign', body: {});

  Future<ServerMessage> sendMessage(String deviceToken, String body, {String? imageUrl}) async {
    try {
      final data = await _request('POST', '/api/device/$deviceToken/messages', body: {'body': body, 'imageUrl': ?imageUrl});
      return ServerMessage.fromJson(data['message'] as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.status == 410) throw ApiGone();
      rethrow;
    }
  }

  Future<void> setCredentials(String deviceToken, String username, String password) =>
      _request('POST', '/api/device/$deviceToken/credentials', body: {'username': username, 'password': password});

  Future<ClaimResult> login(String username, String password, {required String platform, required String model}) async {
    final data = await _request('POST', '/api/device/login', body: {'username': username, 'password': password, 'platform': platform, 'model': model});
    final device = data['device'] as Map<String, dynamic>;
    return ClaimResult(deviceToken: data['deviceToken'] as String, deviceId: (device['id'] as num).toInt(), deviceName: device['name'] as String);
  }

  Future<void> postMood(String deviceToken, String day, int mood) =>
      _request('POST', '/api/device/$deviceToken/mood', body: {'day': day, 'mood': mood});

  Future<List<Map<String, dynamic>>> fetchTasks(String deviceToken, int after) async {
    final data = await _request('GET', '/api/device/$deviceToken/tasks?after=$after');
    return [for (final t in (data['tasks'] as List)) t as Map<String, dynamic>];
  }

  Future<void> setTaskDone(String deviceToken, int taskId, bool done) =>
      _request('PATCH', '/api/device/$deviceToken/tasks', body: {'id': taskId, 'done': done});

  Future<List<ServerMessage>> fetchMessages(String deviceToken, int after) async {
    try {
      final data = await _request('GET', '/api/device/$deviceToken/messages?after=$after');
      return [for (final m in (data['messages'] as List)) ServerMessage.fromJson(m as Map<String, dynamic>)];
    } on ApiException catch (e) {
      if (e.status == 410) throw ApiGone();
      rethrow;
    }
  }
}
