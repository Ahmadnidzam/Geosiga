import 'package:geosiga_map/geosiga_map.dart';

import 'evac_package.dart';
import 'hazard_map.dart';
import 'map_assets.dart';

/// One assembly point and the road route to it (null: no connected road).
class RouteOption {
  const RouteOption(this.place, this.route);

  final Map<String, dynamic> place;
  final RouteResult? route;

  String get name => '${place['name']}';

  LatLng get point => LatLng(
    (place['latitude'] as num).toDouble(),
    (place['longitude'] as num).toDouble(),
  );

  /// Lower is better: length, with metres inside avoided zones counted heavily.
  double get score => route == null
      ? double.infinity
      : route!.metres + route!.zoneMetres * HazardRaster.avoidWeight;
}

/// Routes to the three nearest assembly points on the phone, around PVMBG
/// zones (MB-14). The first option is the best one.
class EvacRoutes {
  static List<HazardRaster>? _rasters;

  /// Zone rasters for routing, decoded once per app run.
  static Future<List<HazardRaster>> rasters() async {
    if (_rasters != null) return _rasters!;
    final out = <HazardRaster>[];
    for (final l in await HazardMapStore.load()) {
      final r = await l.raster();
      if (r != null) out.add(r);
    }
    return _rasters = out;
  }

  /// Whether [p] lies in a zone routes avoid (KRB II-III or recommended
  /// zone), read from the PVMBG tiles as published.
  static Future<bool> insideZone(LatLng p) async =>
      (await rasters()).any((r) => r.weightAt(p) >= HazardRaster.avoidWeight);

  /// Call after new tiles are downloaded.
  static void forgetRasters() => _rasters = null;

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
    if (near.isEmpty) return const [];
    final routes = await RoadGraph.routeManyInBackground(
      map.graph,
      me,
      [for (final p in near) RouteOption(p, null).point],
      mode: mode,
      hazards: await rasters(),
    );
    return [
      for (var i = 0; i < near.length; i++) RouteOption(near[i], routes[i]),
    ]..sort((a, b) => a.score.compareTo(b.score));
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
