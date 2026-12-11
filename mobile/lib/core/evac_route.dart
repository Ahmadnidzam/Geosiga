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

/// Destinations on the phone, offline (keputusan "Tujuan evakuasi"): first
/// the nearest safe point computed from the PVMBG zones, then the three
/// nearest pemda assembly points, all routed around the zones (MB-14).
class EvacRoutes {
  static const safeName = 'Titik aman terdekat';
  static const safeNote =
      'Titik aman dihitung di HP dari peta zona PVMBG: titik jalan terdekat di luar '
      'KRB dan zona rekomendasi, lebih dari 500 m lewat jalan dari zona. Bukan tempat '
      'pengungsian resmi; ikuti arahan petugas.';

  static List<HazardRaster>? _rasters, _avoid;

  /// Zone rasters for routing, decoded once per app run.
  static Future<List<HazardRaster>> rasters() async {
    if (_rasters != null) return _rasters!;
    final out = <HazardRaster>[], avoid = <HazardRaster>[];
    for (final l in await HazardMapStore.load()) {
      final r = await l.raster();
      if (r == null) continue;
      out.add(r);
      if (l.role == HazardRole.avoid) avoid.add(r);
    }
    _avoid = avoid;
    return _rasters = out;
  }

  /// Whether [p] lies in a zone routes avoid (KRB II-III or recommended
  /// zone), read from the PVMBG tiles as published.
  static Future<bool> insideZone(LatLng p) async =>
      (await rasters()).any((r) => r.weightAt(p) >= HazardRaster.avoidWeight);

  /// Call after new tiles are downloaded.
  static void forgetRasters() => _rasters = _avoid = null;

  static Future<List<RouteOption>> plan(
    EvacPackage package,
    MapAssets map,
    LatLng me,
    TravelMode mode,
  ) async {
    const d = Distance();
    final places = [...package.assemblyPoints]
      ..sort(
        (a, b) => d
            .as(LengthUnit.Meter, me, RouteOption(a, null).point)
            .compareTo(d.as(LengthUnit.Meter, me, RouteOption(b, null).point)),
      );
    final near = places.take(3).toList();
    final hazards = await rasters();
    final r = await RoadGraph.planInBackground(
      map.graph,
      me,
      [for (final p in near) RouteOption(p, null).point],
      mode: mode,
      hazards: hazards,
      safeZones: _avoid ?? const [],
    );
    final safe = r.safe;
    return [
      // Already clear of every zone (0 m): no computed destination needed.
      if (safe != null && safe.metres > 0)
        RouteOption({
          'name': safeName,
          'latitude': safe.points.last.latitude,
          'longitude': safe.points.last.longitude,
          'computed': true,
        }, safe),
      ...[
        for (var i = 0; i < near.length; i++) RouteOption(near[i], r.routes[i]),
      ]..sort((a, b) => a.score.compareTo(b.score)),
    ];
  }
}

/// Zone sentence shown with a route, from the official tiles (MB-14).
String zoneNote(RouteResult r, {required bool inside}) {
  if (inside) {
    return 'Lokasi Anda berada di dalam zona bahaya menurut peta PVMBG '
        '(KRB II–III atau zona rekomendasi). Ini jalan tercepat keluar zona; '
        '${fmtMetres(r.zoneMetres)} di antaranya masih di dalam zona.';
  }
  return r.zoneMetres > 0
      ? 'Rute masih melewati zona bahaya ${fmtMetres(r.zoneMetres)} karena tidak ada jalan lain.'
      : 'Rute menghindari KRB II–III dan zona rekomendasi PVMBG.';
}
