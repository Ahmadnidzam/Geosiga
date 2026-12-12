import 'dart:async';

import 'package:flutter/foundation.dart';

import 'alert_notifier.dart';
import 'device_session.dart';
import 'evac_package.dart';
import 'format.dart';
import 'geosiga_api.dart';
import 'location.dart';

/// What is happening around the user, from official alerts only.
enum NearbyState { locating, unavailable, notCurrent, safe, notice, threat }

/// Official status and alerts, polled once for every tab (UI-07). The server
/// matches alerts to the position; this only sorts the result.
class LiveData extends ChangeNotifier {
  LiveData(this.api, this.session);

  final GeosigaApi api;
  final DeviceSession session;

  Payload? status;
  Payload? alerts;

  /// The last refresh failed and nothing was stored to fall back on.
  bool failed = false;

  bool _locating = true;
  bool _disposed = false;
  Timer? _timer;
  int _ticks = 0;
  Set<String> _prepared = {};
  String? _preparedAtPoint;
  DateTime _preparedAt = DateTime(2000);

  /// Quakes and ground movement count as nearby for a day, like the server's
  /// rule for an affected region.
  static const _pointEventAge = Duration(hours: 24);

  void start() {
    refresh();
    locate();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      refresh();
      if (++_ticks % 10 == 0) locate(); // every 5 minutes
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }

  void _tell() {
    if (!_disposed) notifyListeners();
  }

  /// Reads the real position again, then matches alerts against it.
  Future<void> locate() async {
    final before = session.alertsQuery;
    final pos = await currentPosition();
    if (_disposed) return;
    if (pos != null) await session.rememberPoint(pos.latitude, pos.longitude);
    _locating = false;
    if (session.alertsQuery != before) await refresh();
    _tell();
  }

  Future<void> refresh() async {
    final q = session.alertsQuery;
    try {
      final results = await Future.wait([
        api.load('status'),
        api.load(q == null ? 'alerts' : 'alerts?$q'),
      ]);
      // A slower answer for an older position must not replace a newer one.
      if (_disposed || q != session.alertsQuery) return;
      status = results[0];
      alerts = results[1];
      failed = false;
      _tell();
    } on Exception {
      failed = true;
      _tell();
      return;
    }
    try {
      await _act();
    } on Exception catch (e) {
      // A notification problem must not make fresh data look unavailable.
      debugPrint('Preparing for alerts failed: $e');
    }
  }

  /// Every alert with a GEOSIGA tier, most serious first.
  List<Map<String, dynamic>> get active =>
      ((alerts?.body['alerts'] as List?) ?? [])
          .cast<Map<String, dynamic>>()
          .where((a) => a['tier'] != null)
          .toList();

  /// Active alerts that concern the user's position.
  List<Map<String, dynamic>> get mine => active.where((a) {
    if (a['for_you'] != true) return false;
    if (a['kind'] != 'earthquake' && a['kind'] != 'ground_movement') {
      return true;
    }
    final at = DateTime.tryParse('${a['published_at']}');
    return at == null || DateTime.now().difference(at) < _pointEventAge;
  }).toList();

  /// The alert that opens the evacuation procedure: tier 2 and up.
  Map<String, dynamic>? get threat =>
      mine.where((a) => (a['tier'] as num) >= 2).firstOrNull;

  bool get notCurrent =>
      failed || (status?.notCurrent ?? false) || (alerts?.notCurrent ?? false);

  NearbyState get nearby {
    if (alerts == null) {
      return failed ? NearbyState.unavailable : NearbyState.locating;
    }
    if (threat != null) return NearbyState.threat;
    if (mine.isNotEmpty) return NearbyState.notice;
    if (session.alertsQuery == null) {
      return _locating ? NearbyState.locating : NearbyState.unavailable;
    }
    // Old data can never show that a place is clear (Technical Provisions 8.4).
    return notCurrent ? NearbyState.notCurrent : NearbyState.safe;
  }

  /// Time of the official volcano status behind the screen.
  String get updated {
    final feeds = status?.meta['feeds'] as Map<String, dynamic>?;
    final feed = feeds?['magma.volcano-status'] as Map<String, dynamic>?;
    return fmtTime(feed?['fetched_at'] ?? status?.savedAt.toIso8601String());
  }

  /// In-app fallback (MB-04) and evacuation package (MB-05). Stored copies
  /// never trigger notifications.
  Future<void> _act() async {
    if (alerts!.notCurrent) return;
    final near = mine;
    final ids = {for (final m in near) '${m['id']}'};
    final saved = (await EvacPackage.load()).savedAt;
    final now = DateTime.now();
    // Prepare before the network may go: at once for a new alert, then every
    // half hour while it lasts; without alerts only daily.
    final due =
        ids.isNotEmpty ||
        saved == null ||
        now.difference(saved) > const Duration(hours: 24);
    if (ids.difference(_prepared).isNotEmpty ||
        _preparedAtPoint != session.alertsQuery && ids.isNotEmpty ||
        (due && now.difference(_preparedAt) > const Duration(minutes: 30))) {
      _prepared = ids;
      _preparedAt = now;
      _preparedAtPoint = session.alertsQuery;
      unawaited(EvacPackage.refresh(api, session, near));
    }
    for (final m in near) {
      await AlertNotifier.instance.show(m);
    }
  }
}
