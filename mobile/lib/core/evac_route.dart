import 'package:geosiga_map/geosiga_map.dart';

import 'evac_package.dart';
import 'hazard_map.dart';
import 'map_assets.dart';

/// One destination and the road route to it (null: no connected road):
/// the computed safe point, or a pemda assembly point.
class RouteOption {
  const RouteOption(this.place, this.route);

  final Map<String, dynamic> place;
  final RouteResult? route;

  String get name => '${place['name']}';

  /// True for the safe point computed on the phone (not a pemda location).
  bool get computed => place['computed'] == true;

  LatLng get point => LatLng(
    (place['latitude'] as num).toDouble(),
    (place['longitude'] as num).toDouble(),
  );

  /// Lower is better: length, with metres inside avoided zones counted heavily.
  double get score => route == null
      ? double.infinity
      : route!.metres + route!.zoneMetres * HazardRaster.avoidWeight;
}

/// Destinations on the phone, offline: the nearest pemda assembly points
/// first, then the safe point computed from the PVMBG zones, all routed
/// around the zones (MB-14, MB-18).
class EvacRoutes {
  static const safeName = 'Titik aman terdekat';
  static const safeNote =
      'Titik aman dihitung di HP dari peta zona PVMBG: titik jalan terdekat di luar '
      'KRB dan zona rekomendasi, lebih dari 500 m lewat jalan dari zona. Bukan tempat '
      'pengungsian resmi; ikuti arahan petugas.';

  /// Per scope: every weighted raster, and only those routes avoid.
  static final _cache =
      <String, ({List<HazardRaster> all, List<HazardRaster> avoid})>{};

  /// Zone rasters for routing, decoded once per app run.
  static Future<({List<HazardRaster> all, List<HazardRaster> avoid})> rasters([
    String scope = '',
  ]) async {
    final hit = _cache[scope];
    if (hit != null) return hit;
    final out = <HazardRaster>[], avoid = <HazardRaster>[];
    for (final l in await HazardMapStore.load(scope: scope)) {
      final r = await l.raster();
      if (r == null) continue;
      out.add(r);
      if (l.role == HazardRole.avoid) avoid.add(r);
    }
    return _cache[scope] = (all: out, avoid: avoid);
  }

  /// Whether [p] lies in a zone routes avoid (KRB II-III or recommended
  /// zone), read from the PVMBG tiles as published.
  static Future<bool> insideZone(LatLng p, {String scope = ''}) async =>
      (await rasters(scope)).avoid.any((r) => _blocks(r, p));

  /// Whether the stored PVMBG zones include [p]; if not, nothing may be said
  /// about zones there.
  static Future<bool> zonesKnown(LatLng p, {String scope = ''}) async =>
      _known((await rasters(scope)).avoid, p);

  /// Both KRB and the recommended zone are needed: with one missing, a "safe"
  /// point could lie inside it.
  static bool _known(List<HazardRaster> avoid, LatLng p) => const [
    'krb',
    'rekomendasi',
  ].every((k) => avoid.any((r) => r.key == k && r.covers(p)));

  static bool _blocks(HazardRaster r, LatLng p) =>
      r.weightAt(p) >= HazardRaster.avoidWeight;

  /// Call after new tiles are downloaded.
  static void forgetRasters([String scope = '']) => _cache.remove(scope);

  /// [kind] is the alert kind.
  static Future<List<RouteOption>> plan(
    EvacPackage package,
    MapAssets map,
    LatLng me, {
    String kind = 'volcano',
    String scope = '',
  }) async {
    const d = Distance();
    final places = [...package.assemblyPoints]
      ..sort(
        (a, b) => d
            .as(LengthUnit.Meter, me, RouteOption(a, null).point)
            .compareTo(d.as(LengthUnit.Meter, me, RouteOption(b, null).point)),
      );
    final near = places.take(3).toList();
    final zones = await rasters(scope);
    final r = await RoadGraph.planInBackground(
      map.graph,
      me,
      [for (final p in near) RouteOption(p, null).point],
      hazards: zones.all,
      // The zones are volcanic, so only a volcano alert gets a computed point.
      safeZones: kind == 'volcano' && _known(zones.avoid, me)
          ? zones.avoid
          : const [],
    );
    final safe = r.safe;
    final pemda = [
      for (var i = 0; i < near.length; i++) RouteOption(near[i], r.routes[i]),
    ];
    return rank(
      pemda,
      // Already clear of every zone (0 m): no computed destination needed.
      safe != null && safe.metres > 0
          ? RouteOption({
              'name': safeName,
              'latitude': safe.points.last.latitude,
              'longitude': safe.points.last.longitude,
              'computed': true,
            }, safe)
          : null,
      kind: kind,
      inZone: (p) => zones.avoid.any((z) => _blocks(z, p)),
    );
  }

  /// Order of destinations, best first. Pemda points replace the computed one
  /// (keputusan 13 Des 2026) when a road reaches them outside the zones. In a
  /// volcano alert a point inside a zone to avoid is never a destination; for
  /// other hazards it comes last.
  static List<RouteOption> rank(
    List<RouteOption> pemda,
    RouteOption? safe, {
    required String kind,
    required bool Function(LatLng) inZone,
  }) {
    final sorted = [...pemda]..sort((a, b) => a.score.compareTo(b.score));
    final outside = sorted.where((o) => !inZone(o.point));
    return [
      ...outside.where((o) => o.route != null),
      ?safe,
      ...outside.where((o) => o.route == null),
      if (kind != 'volcano') ...sorted.where((o) => inZone(o.point)),
    ];
  }

  /// Why there is no destination, without guessing that the user is safe.
  static String noDestination({
    required String kind,
    required bool known,
    required bool inside,
  }) => kind != 'volcano'
      ? 'Belum ada titik kumpul dari pemda di sekitar Anda.'
      : !known
      ? 'Peta zona PVMBG untuk lokasi ini belum tersimpan, jadi titik aman belum bisa dihitung.'
      : inside
      ? 'Lokasi Anda berada di dalam zona bahaya menurut peta PVMBG, tetapi titik aman yang terhubung jalan tidak ditemukan di peta yang tersimpan.'
      : 'Posisi Anda di luar KRB II–III dan zona rekomendasi PVMBG, dan belum ada titik kumpul pemda yang bisa dituju.';
}

/// Says when the nearest mapped road is far: that stretch is not in the
/// route's length or time. Empty when the user is at a road.
String offRoadNote(RouteResult r, LatLng me) {
  final gap = const Distance().as(LengthUnit.Meter, me, r.points.first);
  return gap < 100 || !beforeRoute(me, r.points)
      ? ''
      : 'Jalan terdekat di peta berjarak ${fmtMetres(gap)} dari Anda (garis lurus), belum termasuk jarak dan waktu rute. ';
}

/// Zone sentence shown with a route, from the official tiles (MB-14).
String zoneNote(RouteResult r, {required bool inside, required bool known}) {
  if (!known) return 'Peta zona PVMBG untuk lokasi ini belum tersimpan di HP.';
  if (inside) {
    return 'Lokasi Anda berada di dalam zona bahaya menurut peta PVMBG '
        '(KRB II–III atau zona rekomendasi). Rute ini memilih jalan dengan jarak di dalam zona sependek mungkin; '
        '${fmtMetres(r.zoneMetres)} di antaranya masih di dalam zona.';
  }
  return r.zoneMetres > 0
      ? 'Rute masih melewati zona bahaya ${fmtMetres(r.zoneMetres)} karena tidak ada jalan lain.'
      : 'Rute menghindari KRB II–III dan zona rekomendasi PVMBG.';
}
