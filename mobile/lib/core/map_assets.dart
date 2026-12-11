import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geosiga_map/geosiga_map.dart';

/// Offline map assets bundled in the app (MB-11), loaded once.
class MapAssets {
  MapAssets._(this.base, this.graph);

  final BaseMapData base;

  /// Raw graph bytes; routes are computed in a background isolate.
  final ByteData graph;

  static Future<MapAssets>? _loading;

  static Future<MapAssets> load() => _loading ??= () async {
    final base = await rootBundle.load('assets/map/magelang_base.bin');
    final graph = await rootBundle.load('assets/map/magelang_graph.bin');
    return MapAssets._(await compute(BaseMapData.parse, base), graph);
  }();
}
