import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Alerts received by push, kept on the phone so their action page opens
/// without signal even when the stored alert list is older than the push.
class AlertInbox {
  static const _key = 'pushed_alerts';
  static const _keep = 20;

  /// Push data (all strings) as an alert map like the API's; null if unusable.
  static Map<String, dynamic>? fromPush(Map<String, dynamic> data) {
    final id = int.tryParse('${data['alert_id'] ?? data['id']}');
    final tier = int.tryParse('${data['tier']}');
    if (id == null || tier == null) return null;
    return {...data, 'id': id, 'tier': tier}..remove('alert_id');
  }

  static Future<Map<String, dynamic>> _all(SharedPreferences prefs) async {
    await prefs.reload(); // a background isolate may have written
    final raw = prefs.getString(_key);
    return raw == null ? {} : jsonDecode(raw) as Map<String, dynamic>;
  }

  static Future<void> save(Map<String, dynamic> alert) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await _all(prefs)
      ..['${alert['id']}'] = alert;
    while (all.length > _keep) {
      all.remove(all.keys.first); // oldest first
    }
    await prefs.setString(_key, jsonEncode(all));
  }

  static Future<Map<String, dynamic>?> find(String? id) async {
    if (id == null) return null;
    final all = await _all(await SharedPreferences.getInstance());
    return all[id] as Map<String, dynamic>?;
  }
}
