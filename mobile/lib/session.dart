import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'chat.dart';
import 'plan.dart';
import 'config.dart';
import 'tracker.dart';

/// Makes the session available to every screen (and rebuilds them when it changes).
class SessionScope extends InheritedNotifier<AppSession> {
  const SessionScope({super.key, required AppSession session, required super.child}) : super(notifier: session);

  static AppSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()!.notifier!;
}

/// This phone's link to the server. It never holds an admin password: only the secret
/// device token that the pairing code was traded for.
class AppSession extends ChangeNotifier {
  AppSession() {
    tracker = Tracker(this);
    chat = ChatController(this);
    plans = PlanController();
    plans.pushDone = (id, done) async {
      final t = deviceToken;
      if (t != null) await api.setTaskDone(t, id, done);
    };
  }

  late final Tracker tracker;
  late final ChatController chat;
  late final PlanController plans;
  bool credentialsSet = false;
  bool locked = false; // signed out until the password is typed (cold start)
  String? _pwHash;
  String? _pwSalt;
  String profileName = '';
  int? moodToday; // 1-5, null until answered today

  bool loaded = false;
  String baseUrl = kDefaultBaseUrl;
  String? deviceToken;
  String? deviceName;
  bool trackingEnabled = true;
  String? notice; // shown on the pairing screen (e.g. "this device was removed")

  bool get paired => deviceToken != null;
  ApiClient get api => ApiClient(baseUrl);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    baseUrl = p.getString('baseUrl') ?? kDefaultBaseUrl;
    deviceToken = p.getString('deviceToken');
    deviceName = p.getString('deviceName');
    trackingEnabled = p.getBool('tracking') ?? true;
    _pwHash = p.getString('pwHash');
    _pwSalt = p.getString('pwSalt');
    credentialsSet = _pwHash != null;
    locked = deviceToken != null && credentialsSet;
    profileName = p.getString('profileName') ?? '';
    moodToday = p.getString('moodDay') == dateKey(DateTime.now()) ? p.getInt('mood') : null;
    loaded = true;
    notifyListeners();
    unawaited(plans.load().then((_) => plans.ensureRepeats()).then((_) => plans.rescheduleAll()));

    // Resume after an app restart, without surprising the user with permission prompts.
    if (paired) unawaited(chat.start());
    if (paired && trackingEnabled) unawaited(tracker.start(prompt: false));
  }

  Future<void> setMood(int mood) async {
    final day = dateKey(DateTime.now());
    moodToday = mood;
    final p = await SharedPreferences.getInstance();
    await p.setString('moodDay', day);
    await p.setInt('mood', mood);
    notifyListeners();
    final t = deviceToken;
    if (t != null) {
      try {
        await api.postMood(t, day, mood);
      } catch (_) {}
    }
  }

  Future<void> setProfileName(String v) async {
    profileName = v.trim();
    final p = await SharedPreferences.getInstance();
    await p.setString('profileName', profileName);
    notifyListeners();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('baseUrl', baseUrl);
    await p.setBool('tracking', trackingEnabled);
    if (deviceToken == null) {
      await p.remove('deviceToken');
      await p.remove('deviceName');
    } else {
      await p.setString('deviceToken', deviceToken!);
      await p.setString('deviceName', deviceName ?? '');
    }
  }

  Future<({String platform, String model})> _deviceInfo() async {
    final info = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final a = await info.androidInfo;
      final maker = a.manufacturer.isEmpty ? '' : '${a.manufacturer[0].toUpperCase()}${a.manufacturer.substring(1)} ';
      return (platform: 'android', model: '$maker${a.model}'.trim());
    }
    final i = await info.iosInfo;
    return (platform: 'ios', model: i.utsname.machine);
  }

  Future<void> pair(String rawUrl, String rawCode) async {
    final url = normalizeBaseUrl(rawUrl);
    final code = normalizeCode(rawCode);
    if (url.isEmpty) throw ApiException('Enter the server address.');
    if (code.length != 8) throw ApiException('The pairing code has 8 characters.');

    final info = await _deviceInfo();
    final r = await ApiClient(url).claim(code, platform: info.platform, model: info.model);
    baseUrl = url;
    deviceToken = r.deviceToken;
    deviceName = r.deviceName;
    trackingEnabled = true;
    notice = null;
    credentialsSet = false;
    await _save();
    notifyListeners(); // the gate now asks for a username + password before anything starts
  }

  String _hash(String password, String salt) {
    List<int> d = utf8.encode('$salt:$password');
    for (var i = 0; i < 5000; i++) {
      d = sha256.convert(d).bytes;
    }
    return base64Encode(d);
  }

  Future<void> _rememberPassword(String password) async {
    final r = Random.secure();
    _pwSalt = base64Encode(List.generate(16, (_) => r.nextInt(256)));
    _pwHash = _hash(password, _pwSalt!);
    credentialsSet = true;
    locked = false;
    final p = await SharedPreferences.getInstance();
    await p.setString('pwHash', _pwHash!);
    await p.setString('pwSalt', _pwSalt!);
  }

  void _startServices() {
    unawaited(chat.start());
    unawaited(tracker.start(prompt: true).then((result) async {
      trackingEnabled = result == TrackResult.started;
      await _save();
      notifyListeners();
    }));
  }

  /// First sign-in with the pairing code is done: choose the username + password for next time.
  Future<void> setCredentials(String username, String password) async {
    final t = deviceToken;
    if (t == null) return;
    await api.setCredentials(t, username.trim(), password);
    await _rememberPassword(password);
    notifyListeners();
    _startServices();
  }

  /// Sign in with an existing username + password (reinstall or a new phone).
  Future<void> signIn(String rawUrl, String username, String password) async {
    final url = normalizeBaseUrl(rawUrl);
    if (url.isEmpty) throw ApiException('Enter the server address.');
    if (username.trim().isEmpty || password.isEmpty) throw ApiException('Enter your username and password.');
    final info = await _deviceInfo();
    final r = await ApiClient(url).login(username.trim(), password, platform: info.platform, model: info.model);
    baseUrl = url;
    deviceToken = r.deviceToken;
    deviceName = r.deviceName;
    trackingEnabled = true;
    notice = null;
    await _rememberPassword(password);
    await _save();
    notifyListeners();
    _startServices();
  }

  /// Checked on the phone, so the lock screen also works offline.
  bool unlock(String password) {
    if (_pwHash == null || _pwSalt == null || _hash(password, _pwSalt!) != _pwHash) return false;
    locked = false;
    notifyListeners();
    return true;
  }

  /// Forgot the password: wipe this app's local data (the admin issues a new pairing code).
  Future<void> resetLocal() async {
    await tracker.stop();
    await _forget('Enter a new pairing code from the admin panel to connect again.');
  }

  Future<TrackResult> setTracking(bool on) async {
    if (!on) {
      await tracker.stop();
      trackingEnabled = false;
      await _save();
      notifyListeners();
      return TrackResult.started;
    }
    final result = await tracker.start(prompt: true);
    trackingEnabled = result == TrackResult.started;
    await _save();
    notifyListeners();
    return result;
  }

  /// The user unlinks this phone. The server record is removed too (best effort).
  Future<void> unlink() async {
    final token = deviceToken;
    await tracker.stop();
    if (token != null) {
      try {
        await api.unlink(token);
      } catch (_) {}
    }
    await _forget(null);
  }

  /// The server no longer knows this phone (removed or re-paired in the admin panel).
  Future<void> deviceRemoved() async {
    await tracker.stop();
    await _forget('This device was removed. Enter a new pairing code to connect again.');
  }

  Future<void> _forget(String? message) async {
    await chat.stop(wipe: true);
    _pwHash = null;
    _pwSalt = null;
    credentialsSet = false;
    locked = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pwHash');
    await prefs.remove('pwSalt');
    deviceToken = null;
    deviceName = null;
    trackingEnabled = true;
    notice = message;
    await _save();
    notifyListeners();
  }
}
