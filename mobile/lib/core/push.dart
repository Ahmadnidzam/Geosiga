import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'alert_inbox.dart';
import 'alert_notifier.dart';
import 'device_session.dart';
import 'evac_package.dart';
import 'geosiga_api.dart';
import 'location.dart';

/// FCM data messages handled while the app is in the background or closed.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await AlertNotifier.instance.show(message.data);
  await Push.prepareOffline(GeosigaApi(), message.data);
}

/// Push setup (MB-04): only after alert consent; sends the FCM token and the
/// current location to the server so it can target alerts. FCM is optional:
/// without it the home screen still polls and notifies in-app.
class Push {
  static bool _started = false;

  static Future<void> start(GeosigaApi api, DeviceSession session) async {
    if (session.choice != 'granted' || session.token == null) return;
    try {
      if (!_started) {
        await Firebase.initializeApp();
        FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
        FirebaseMessaging.onMessage.listen((m) async {
          await AlertNotifier.instance.show(m.data);
          await prepareOffline(api, m.data);
        });
        // The server sends to an FCM registration token (HTTP v1 `token` target); the newer
        // register()/onRegistered FID flow is not used by FcmPush yet.
        // ignore: deprecated_member_use
        FirebaseMessaging.instance.onTokenRefresh.listen(
          (t) => _sync(api, session, fcm: t),
        );
        _started = true;
      }
      await _sync(
        api,
        session,
        // ignore: deprecated_member_use
        fcm: await FirebaseMessaging.instance.getToken(),
      );
    } on Exception catch (e) {
      debugPrint('Push unavailable, in-app polling only: $e');
      await _sync(api, session);
    }
  }

  /// Principle (MB-05): an alert that reaches the phone is stored for offline
  /// use at once, after the notification is shown: the alert itself (its
  /// action page opens without signal) and the evacuation package (region,
  /// assembly points, guidance for this alert, PVMBG zone tiles).
  static Future<void> prepareOffline(
    GeosigaApi api,
    Map<String, dynamic> data,
  ) async {
    final alert = AlertInbox.fromPush(data);
    if (alert == null) return;
    await AlertInbox.save(alert);
    await EvacPackage.refresh(api, await DeviceSession.load(), [alert]);
  }

  static Future<void> _sync(
    GeosigaApi api,
    DeviceSession session, {
    String? fcm,
  }) async {
    final pos = await currentPosition();
    if (pos != null) await session.rememberPoint(pos.latitude, pos.longitude);
    try {
      await api.send(
        'PATCH',
        'devices/me',
        token: session.token,
        body: {
          'fcm_token': ?fcm,
          if (pos != null) 'latitude': pos.latitude,
          if (pos != null) 'longitude': pos.longitude,
        },
      );
    } on ApiError catch (e) {
      debugPrint('Device sync failed: ${e.message}');
    }
  }
}
