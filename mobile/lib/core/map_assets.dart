import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geosiga_map/geosiga_map.dart';

import 'area_pack.dart';

/// Roads for drawing and routing: bundled for Kabupaten Magelang (MB-11),
/// downloaded around the user elsewhere (MB-18).
class MapAssets {
  MapAssets(this.base, this.graph);

  final BaseMapData base;

  /// Raw graph bytes; routes are computed in a background isolate.
  final ByteData graph;

  static Future<MapAssets>? _loading;

  static Future<MapAssets> load() => _loading ??= () async {
    final base = await rootBundle.load('assets/map/magelang_base.bin');
    final graph = await rootBundle.load('assets/map/magelang_graph.bin');
    return MapAssets(await compute(BaseMapData.parse, base), graph);
  }();

  static bool _bundledCovers(LatLng p) =>
      p.latitude > -7.71 &&
      p.latitude < -7.32 &&
      p.longitude > 110.03 &&
      p.longitude < 110.45;

  /// Roads that cover [p], or null when none are on the phone.
  static Future<MapAssets?> forPoint(LatLng p) async {
    try {
      return await AreaPack.assetsFor(p) ??
          (_bundledCovers(p) ? await load() : null);
    } on Object {
      return null;
    }
  }
}
