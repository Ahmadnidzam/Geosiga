import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'format.dart';

/// Tiered alert notifications (MB-04), carrying over what U-03 verified on a
/// device: one sound per tier, tier 3 on the alarm stream at max volume with a
/// vibration that ends with the siren, full-screen, shown up to 3 times until
/// the app is opened. Used for FCM pushes and the in-app polling fallback.
class AlertNotifier {
  AlertNotifier._();

  static final instance = AlertNotifier._();

  static const _volume = MethodChannel('geosiga/alarm_volume');
  static const _repeats = 3;
  static const _gap = Duration(seconds: 30);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  // Tier t uses the U-03 sound of level t+1; vibration patterns from U-03.
  static const _vibration = {
    1: [0, 300, 200, 300],
    2: [0, 600, 300, 600, 300, 600],
    3: [
      0,
      1000,
      300,
      1000,
      300,
      1400,
    ], // 4000 ms = length of geosiga_level4.wav
  };
  static const _names = {1: 'Perhatian', 2: 'Bersiap', 3: 'Darurat'};

  Future<void> init({void Function(String? payload)? onOpen}) async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
      onDidReceiveNotificationResponse: (r) => onOpen?.call(r.payload),
    );
    _ready = true;
  }

  /// Payload of the notification that launched the app, if any.
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    return details?.didNotificationLaunchApp == true
        ? details!.notificationResponse?.payload
        : null;
  }

  /// Ask for notification and full-screen permissions (foreground only).
  Future<void> requestPermissions() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.requestFullScreenIntentPermission();
  }

  /// Show an alert once per id. [a] holds server fields (strings or numbers).
  Future<void> show(Map<String, dynamic> a) async {
    final tier = int.tryParse('${a['tier']}') ?? 0;
    final id = int.tryParse('${a['alert_id'] ?? a['id']}');
    if (tier < 1 || id == null || !await _firstTime(id)) return;
    await init();

    final emergency = tier >= 3;
    final level = tier.clamp(1, 3) + 1;
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        // Android fixes sound and vibration per channel; bump the suffix to change them.
        'alert_tier_${tier.clamp(1, 3)}_v1',
        'Peringatan ${_names[tier.clamp(1, 3)]}',
        importance: emergency ? Importance.max : Importance.high,
        priority: emergency ? Priority.max : Priority.high,
        sound: RawResourceAndroidNotificationSound('geosiga_level$level'),
        audioAttributesUsage: emergency
            ? AudioAttributesUsage.alarm
            : AudioAttributesUsage.notification,
        vibrationPattern: Int64List.fromList(_vibration[tier.clamp(1, 3)]!),
        fullScreenIntent: emergency,
        category: emergency ? AndroidNotificationCategory.alarm : null,
        styleInformation: const BigTextStyleInformation(''),
      ),
    );
    final title = '${a['title']}';
    final body = [
      if (a['official_level'] != null) 'Status resmi: ${a['official_level']}',
      'Sumber: ${a['source'] == 'BMKG' ? 'BMKG' : 'MAGMA Indonesia, PVMBG'}',
      '$companionNote. Ikuti arahan petugas.',
    ].join('\n');

    if (emergency) await _maximizeVolume();
    await _plugin.show(
      id: id * 10,
      title: title,
      body: body,
      payload: '$id',
      notificationDetails: details,
    );
    if (!emergency) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pending_emergency', id);
    for (var k = 1; k < _repeats; k++) {
      final at = tz.TZDateTime.now(tz.UTC).add(_gap * k);
      final label = '$title (${k + 1}/$_repeats)';
      try {
        await _plugin.zonedSchedule(
          id: id * 10 + k,
          title: label,
          body: body,
          scheduledDate: at,
          notificationDetails: details,
          payload: '$id',
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } on PlatformException {
        // Exact alarms not granted (Android 14 default): accept a slightly late repeat.
        await _plugin.zonedSchedule(
          id: id * 10 + k,
          title: label,
          body: body,
          scheduledDate: at,
          notificationDetails: details,
          payload: '$id',
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  /// The user opened the app: stop pending emergency repeats and restore volume.
  Future<void> acknowledge() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('pending_emergency');
    if (id != null) {
      await init();
      for (var k = 1; k < _repeats; k++) {
        await _plugin.cancel(id: id * 10 + k);
      }
      await prefs.remove('pending_emergency');
    }
    final before = prefs.getInt('alarm_volume_before');
    if (before != null) {
      await _volume
          .invokeMethod('restore', before)
          .catchError((Object _) => null);
      await prefs.remove('alarm_volume_before');
    }
  }

  Future<void> _maximizeVolume() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final before = await _volume.invokeMethod<int>('maximize');
      if (before != null && !prefs.containsKey('alarm_volume_before')) {
        await prefs.setInt('alarm_volume_before', before);
      }
    } on MissingPluginException {
      // shortcut: the volume channel lives in MainActivity, so a push handled while the app is
      // closed plays at the current alarm volume; move it into a plugin if that proves too quiet.
    } on PlatformException {
      // Same as above.
    }
  }

  /// Remembers shown ids (last 200) so push and polling never double-notify.
  Future<bool> _firstTime(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList('seen_alerts') ?? [];
    if (seen.contains('$id')) return false;
    seen.add('$id');
    await prefs.setStringList(
      'seen_alerts',
      seen.length > 200 ? seen.sublist(seen.length - 200) : seen,
    );
    return true;
  }
}
