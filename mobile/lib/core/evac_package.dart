import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geosiga_map/geosiga_map.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'area_pack.dart';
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

  /// Counts up when new package data or roads were stored, so open pages reload.
  static final changed = ValueNotifier(0);

  /// The last download for the user's alerts did not finish.
  static bool failed = false;

  /// Region whose real zones, roads and guides the drill uses (MB-08).
  static const drillRegion = 'kabupaten-magelang';

  /// Practice position on the slope of Merapi, inside KRB III on the PVMBG map.
  static const drillPoint = LatLng(-7.57, 110.385);

  /// Storage for the drill's zones, apart from the user's own.
  static const drillScope = '_drill';

  List<Map<String, dynamic>> get assemblyPoints =>
      ((region?['assembly_points'] as List?) ?? [])
          .cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get localGuides =>
      ((region?['local_guides'] as List?) ?? []).cast<Map<String, dynamic>>();

  /// What to prepare: the lowest-tier template of the hazard, unless that is
  /// already the main list.
  Map<String, dynamic>? prepareFor(Map<String, dynamic> alert) =>
      ((alert['tier'] as num?) ?? 1) < 2
      ? null
      : templates
            .where((t) => t['kind'] == alert['kind'] && t['tier'] == 1)
            .firstOrNull;

  /// Hazard whose steps apply, as on the server: a quake reaches tier 3 only
  /// for tsunami potential.
  static Object? _stepsKind(Map<String, dynamic> alert) =>
      alert['kind'] == 'earthquake' && ((alert['tier'] as num?) ?? 1) >= 3
      ? 'tsunami'
      : alert['kind'];

  /// Pemda guides written for this kind of hazard; they replace the system's
  /// steps (keputusan 13 Des 2026).
  List<Map<String, dynamic>> pemdaStepsFor(Map<String, dynamic> alert) =>
      localGuides.where((g) => g['kind'] == _stepsKind(alert)).toList();

  /// Steps for an alert: AI/region-adapted guidance if stored, else the template.
  Map<String, dynamic>? guidanceFor(Map<String, dynamic> alert) {
    final stored = alertGuidance['${alert['id']}'];
    if (stored is Map<String, dynamic>) return stored;
    final tier = (alert['tier'] as num?)?.toInt() ?? 1;
    final matches =
        templates
            .where(
              (t) =>
                  t['kind'] == _stepsKind(alert) && (t['tier'] as num) <= tier,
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
      final slug = await _regionAt(api, session);
      // Outside every registered region there are no pemda points or guides;
      // without a known position the last region stays.
      final region = slug == null
          ? (session.alertsQuery == null ? current.region : null)
          : await api.send('GET', 'regions/$slug');
      final templates =
          ((await api.send('GET', 'guidance'))['templates'] as List)
              .cast<Map<String, dynamic>>();
      final guidance = Map<String, dynamic>.from(current.alertGuidance);
      for (final a in alerts) {
        // Asked again every time: a new PVMBG recommendation changes the steps.
        try {
          final g = await api.send(
            'GET',
            'alerts/${a['id']}/guidance${slug == null ? '' : '?region=$slug'}',
          );
          guidance['${a['id']}'] = g['guidance'];
        } on ApiError catch (e) {
          if (e.status != 404) rethrow; // 404: no steps exist for this alert
        }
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
      // Steps are usable now; zones and roads take longer.
      changed.value++;
      if (slug != null) {
        failed = !await HazardMapStore.refresh(api, slug);
      } else if (session.alertsQuery != null && alerts.any(AreaPack.routed)) {
        await AreaPack.prepare(api, session.alertsQuery!);
        failed = AreaPack.status.value == AreaStatus.unavailable;
      } else {
        failed = false;
      }
      EvacRoutes.forgetRasters();
      changed.value++;
      return next;
    } on Object {
      // Unreachable server or unexpected payload: keep the last good package.
      failed = true;
      return current;
    }
  }

  /// Real Magelang data for a drill, downloaded each time so it is in sync;
  /// throws without internet. [alert] is the made-up scenario.
  static Future<EvacPackage> forDrill(
    GeosigaApi api,
    Map<String, dynamic> alert,
  ) async {
    final region = await api.send('GET', 'regions/$drillRegion');
    final templates = ((await api.send('GET', 'guidance'))['templates'] as List)
        .cast<Map<String, dynamic>>();
    if (!await HazardMapStore.refresh(api, drillRegion, scope: drillScope)) {
      throw const ApiError('Peta zona latihan belum bisa diunduh.');
    }
    EvacRoutes.forgetRasters(drillScope);
    final guidance = <String, dynamic>{};
    final live = await api.send('GET', 'alerts?region=$drillRegion');
    final real = ((live['alerts'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .where(
          (a) =>
              a['for_you'] == true &&
              a['kind'] == alert['kind'] &&
              a['tier'] == alert['tier'],
        )
        .firstOrNull;
    if (real != null) {
      final g = await api.send(
        'GET',
        'alerts/${real['id']}/guidance?region=$drillRegion',
      );
      guidance['${alert['id']}'] = g['guidance'];
    }
    return EvacPackage(region, templates, guidance, DateTime.now());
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
