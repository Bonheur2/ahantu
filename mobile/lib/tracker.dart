import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

import 'api.dart';
import 'session.dart';

enum TrackResult { started, servicesOff, denied, deniedForever }

/// Reports this phone's location to the server, including while the app is in the background.
///
/// Android shows a permanent "sharing location" notification while this runs (required by the OS).
/// iOS shows the blue location indicator. Neither can be hidden, so the person holding the phone
/// always knows it is being tracked.
class Tracker extends ChangeNotifier {
  Tracker(this.session);

  final AppSession session;
  final Battery _battery = Battery();

  StreamSubscription<Position>? _sub;
  Timer? _heartbeat;
  Position? _last;
  DateTime _lastAttempt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _sending = false;

  bool running = false;
  bool hasAlways = false;
  bool approximate = false; // true while only a rough IP-based area is being shared
  Timer? _ipTimer;
  TrackResult? problem; // why tracking could not start, if it could not
  DateTime? lastSentAt;
  String? lastError;
  double? lastAccuracy;

  Future<TrackResult> start({bool prompt = true}) async {
    if (running) return TrackResult.started;

    if (!await Geolocator.isLocationServiceEnabled()) {
      // Fallback ONLY while the phone's location switch is off. Never used when the user
      // denied permission, and never alongside GPS.
      _startIpFallback();
      return _fail(TrackResult.servicesOff);
    }
    _stopIpFallback();

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied && prompt) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.deniedForever) return _fail(TrackResult.deniedForever);
    if (perm == LocationPermission.denied || perm == LocationPermission.unableToDetermine) {
      return _fail(TrackResult.denied);
    }

    if (prompt) {
      // Best effort: the notification must be allowed on Android 13+, and "Always" lets
      // tracking restart in the background.
      if (Platform.isAndroid) await Permission.notification.request();
      // Android may otherwise pause the network for a backgrounded app (battery saver / Doze).
      if (Platform.isAndroid && !await Permission.ignoreBatteryOptimizations.isGranted) {
        await Permission.ignoreBatteryOptimizations.request();
      }
      if (perm == LocationPermission.whileInUse) {
        await Permission.locationAlways.request();
        perm = await Geolocator.checkPermission();
      }
    }
    hasAlways = perm == LocationPermission.always;

    final LocationSettings settings = Platform.isAndroid
        ? AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
            intervalDuration: const Duration(seconds: 10),
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'Ahantu is sharing this device\'s location',
              notificationText: 'Open the app and turn off sharing to stop.',
              enableWakeLock: true,
              setOngoing: true,
            ),
          )
        : AppleSettings(
            accuracy: LocationAccuracy.high,
            activityType: ActivityType.otherNavigation,
            distanceFilter: 10,
            pauseLocationUpdatesAutomatically: false,
            showBackgroundLocationIndicator: true,
            allowBackgroundLocationUpdates: true,
          );

    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(
      _onPosition,
      onError: (Object e) {
        lastError = 'Location error: $e';
        notifyListeners();
      },
    );
    // Quick first fix so the dashboard updates right away.
    unawaited(Geolocator.getCurrentPosition().then(_onPosition, onError: (Object _) {}));
    // A phone standing still sends nothing on its own; the heartbeat keeps it "online".
    _heartbeat = Timer.periodic(const Duration(seconds: 60), (_) {
      final p = _last;
      if (p != null) _send(p);
    });

    running = true;
    problem = null;
    notifyListeners();
    return TrackResult.started;
  }

  void _startIpFallback() {
    if (_ipTimer != null || session.deviceToken == null) return;
    approximate = true;
    _ipTick();
    _ipTimer = Timer.periodic(const Duration(minutes: 10), (_) => _ipTick());
  }

  void _stopIpFallback() {
    _ipTimer?.cancel();
    _ipTimer = null;
    if (approximate) {
      approximate = false;
      notifyListeners();
    }
  }

  Future<void> _ipTick() async {
    // GPS switched back on: hand over to real tracking.
    if (await Geolocator.isLocationServiceEnabled()) {
      _stopIpFallback();
      await start(prompt: false);
      return;
    }
    final token = session.deviceToken;
    if (token == null) return;
    try {
      final r = await http.get(Uri.parse('https://ipapi.co/json/')).timeout(const Duration(seconds: 15));
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final lat = (j['latitude'] as num?)?.toDouble();
      final lng = (j['longitude'] as num?)?.toDouble();
      if (lat == null || lng == null) return;
      int? battery;
      try {
        battery = await _battery.batteryLevel;
      } catch (_) {}
      // A huge accuracy radius tells the dashboard this is only a rough area.
      await session.api.postLocation(token, {
        'latitude': lat,
        'longitude': lng,
        'accuracy': 25000,
        'locationOff': true, // server keeps the last exact fix and tells the admin it was turned off
        'battery': ?battery,
      });
      lastSentAt = DateTime.now();
      lastError = null;
    } on ApiException catch (e) {
      if (e.status == 410) {
        _stopIpFallback();
        await session.deviceRemoved();
        return;
      }
      lastError = e.message;
    } catch (_) {}
    notifyListeners();
  }

  TrackResult _fail(TrackResult r) {
    problem = r;
    notifyListeners();
    return r;
  }

  Future<void> stop() async {
    _stopIpFallback();
    await _sub?.cancel();
    _sub = null;
    _heartbeat?.cancel();
    _heartbeat = null;
    _last = null;
    running = false;
    notifyListeners();
  }

  void _onPosition(Position p) {
    _last = p;
    lastAccuracy = p.accuracy;
    if (DateTime.now().difference(_lastAttempt) >= const Duration(seconds: 5)) {
      _send(p);
    } else {
      notifyListeners();
    }
  }

  Future<void> _send(Position p) async {
    final token = session.deviceToken;
    if (token == null || _sending) return;
    _sending = true;
    _lastAttempt = DateTime.now();
    try {
      int? battery;
      try {
        battery = await _battery.batteryLevel;
      } catch (_) {}
      await session.api.postLocation(token, {
        'latitude': p.latitude,
        'longitude': p.longitude,
        'accuracy': p.accuracy,
        if (p.speed >= 0) 'speed': p.speed,
        if (p.heading >= 0) 'heading': p.heading,
        'battery': ?battery,
      });
      lastSentAt = DateTime.now();
      lastError = null;
    } on ApiException catch (e) {
      if (e.status == 410) {
        // Removed from the dashboard: stop sending and forget this registration.
        _sending = false;
        await session.deviceRemoved();
        return;
      }
      lastError = e.message;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }
}
