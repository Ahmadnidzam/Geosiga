import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'device_session.dart';
import 'evac_route.dart';
import 'geosiga_api.dart';
import 'hazard_map.dart';

/// Evacuation package kept on the phone (MB-05): region, assembly points,
/// local guides, action-step templates and per-alert guidance, downloaded
/// while there is signal so it works when the network is gone.
class EvacPackage {
  EvacPackage(this.region, this.templates, this.alertGuidance, this.savedAt);

  final Map<String, dynamic>? region;
  final List<Map<String, dynamic>> templates;
  final Map<String, dynamic> alertGuidance; // alert id -> guidance payload
  final DateTime? savedAt;

  static const _key = 'evac_package';

  List<Map<String, dynamic>> get assemblyPoints =>
      ((region?['assembly_points'] as List?) ?? [])
          .cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get localGuides =>
      ((region?['local_guides'] as List?) ?? []).cast<Map<String, dynamic>>();

  /// Steps for an alert: AI/region-adapted guidance if stored, else the template.
  Map<String, dynamic>? guidanceFor(Map<String, dynamic> alert) {
    final stored = alertGuidance['${alert['id']}'];
    if (stored is Map<String, dynamic>) return stored;
    final tier = (alert['tier'] as num?)?.toInt() ?? 1;
    final matches =
        templates
            .where(
              (t) => t['kind'] == alert['kind'] && (t['tier'] as num) <= tier,
            )
            .toList()
          ..sort((a, b) => (b['tier'] as num).compareTo(a['tier'] as num));
    if (matches.isEmpty) return null;
    final t = matches.first;
    return {
      ...t,
      'mode': 'template',
      'label': t['is_example'] == true
          ? 'CONTOH templat, belum disahkan tim/pemda.'
          : 'Templat arahan.',
    };
  }

  static Future<EvacPackage> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs
        .reload(); // the push handler may have saved from another isolate
    final raw = prefs.getString(_key);
    if (raw == null) return EvacPackage(null, const [], const {}, null);
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return EvacPackage(
      j['region'] as Map<String, dynamic>?,
      ((j['templates'] as List?) ?? []).cast<Map<String, dynamic>>(),
      (j['alert_guidance'] as Map<String, dynamic>?) ?? {},
      DateTime.tryParse('${j['saved_at']}'),
    );
  }

  /// Downloads what is missing or old. [alerts] are alerts that concern the user.
  /// Never throws: a failed refresh keeps the previous package.
  static Future<EvacPackage> refresh(
    GeosigaApi api,
    DeviceSession session,
    List<Map<String, dynamic>> alerts,
  ) async {
    final current = await load();
    try {
      final slug = session.regionSlug ?? await _regionAt(api, session);
      final region = slug == null
          ? current.region
          : await api.send('GET', 'regions/$slug');
      final templates =
          ((await api.send('GET', 'guidance'))['templates'] as List)
              .cast<Map<String, dynamic>>();
      final guidance = Map<String, dynamic>.from(current.alertGuidance);
      for (final a in alerts) {
        if (guidance.containsKey('${a['id']}')) continue;
        final g = await api.send(
          'GET',
          'alerts/${a['id']}/guidance${slug == null ? '' : '?region=$slug'}',
        );
        guidance['${a['id']}'] = g['guidance'];
      }
      if (slug != null) {
        await HazardMapStore.refresh(api, slug);
        EvacRoutes.forgetRasters();
      }
      final next = EvacPackage(region, templates, guidance, DateTime.now());
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'region': region,
          'templates': templates,
          'alert_guidance': guidance,
          'saved_at': next.savedAt!.toIso8601String(),
        }),
      );
      return next;
    } on Object {
      // Unreachable server or unexpected payload: keep the last good package.
      return current;
    }
  }

  static Future<String?> _regionAt(
    GeosigaApi api,
    DeviceSession session,
  ) async {
    final q = session.alertsQuery;
    if (q == null || !q.startsWith('lat=')) return null;
    final list = ((await api.send('GET', 'regions?$q'))['regions'] as List)
        .cast<Map<String, dynamic>>();
    return list.isEmpty ? null : '${list.first['slug']}';
  }
}
