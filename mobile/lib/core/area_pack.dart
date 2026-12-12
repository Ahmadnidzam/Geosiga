import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geosiga_map/geosiga_map.dart';
import 'package:path_provider/path_provider.dart';

import 'geosiga_api.dart';
import 'hazard_map.dart';
import 'map_assets.dart';

enum AreaStatus { idle, preparing, unavailable }

/// Roads and PVMBG zones around an affected user outside Magelang (MB-18).
/// The server builds them once per ~5 km cell; the phone keeps the last one,
/// so the route still works after the signal is gone.
class AreaPack {
  /// What an open evacuation page should say while there is no road map.
  static final status = ValueNotifier(AreaStatus.idle);

  static bool _running = false;
  static (String, MapAssets)? _loaded;

  /// Alerts that come with a route; weather warnings only bring steps.
  static bool routed(Map<String, dynamic> a) =>
      ((a['tier'] as num?) ?? 0) >= 2 && a['kind'] != 'weather';

  static Future<Directory> _dir() async =>
      Directory('${(await getApplicationSupportDirectory()).path}/area');

  static Future<Map<String, dynamic>?> _meta() async {
    final f = File('${(await _dir()).path}/area.json');
    return f.existsSync()
        ? jsonDecode(await f.readAsString()) as Map<String, dynamic>
        : null;
  }

  /// Stored roads when they cover [p] with some margin, else null.
  static Future<MapAssets?> assetsFor(LatLng p) async {
    final m = await _meta();
    if (m == null) return null;
    final c = (m['center'] as List).cast<num>();
    final reach = (m['half_deg'] as num) - 0.02;
    if ((p.latitude - c[0]).abs() > reach ||
        (p.longitude - c[1]).abs() > reach) {
      return null;
    }
    final id = '${m['key']}@${m['roads_at']}';
    if (_loaded?.$1 == id) return _loaded!.$2;
    final dir = await _dir();
    Future<ByteData> read(String name) async =>
        ByteData.sublistView(await File('${dir.path}/$name').readAsBytes());
    final assets = MapAssets(
      await compute(BaseMapData.parse, await read('base.bin')),
      await read('graph.bin'),
    );
    _loaded = (id, assets);
    return assets;
  }

  /// Asks the server for the area at [query] ("lat=..&lng=..") and stores it.
  /// Building takes minutes the first time, so this waits and asks again.
  /// Never throws; one run at a time.
  static Future<void> prepare(GeosigaApi api, String query) async {
    if (_running) return;
    _running = true;
    try {
      for (var i = 0; i < 40; i++) {
        final area = await api.send('GET', 'area?$query');
        switch (area['status']) {
          case 'ready':
            await _store(api, area);
            status.value = AreaStatus.idle;
            return;
          case 'preparing':
            status.value = AreaStatus.preparing;
            await Future<void>.delayed(const Duration(seconds: 15));
          default:
            status.value = AreaStatus.unavailable;
            return;
        }
      }
      status.value = AreaStatus.unavailable;
    } on Object {
      status.value = AreaStatus.unavailable;
    } finally {
      _running = false;
    }
  }

  static Future<void> _store(GeosigaApi api, Map<String, dynamic> area) async {
    final old = await _meta();
    final dir = await (await _dir()).create(recursive: true);
    if (old?['key'] != area['key'] || old?['roads_at'] != area['roads_at']) {
      // Both files first, then the description that makes them count.
      final base = await api.bytes('area/${area['key']}/base.bin');
      final graph = await api.bytes('area/${area['key']}/graph.bin');
      final meta = File('${dir.path}/area.json');
      if (meta.existsSync()) await meta.delete();
      await File('${dir.path}/base.bin').writeAsBytes(base);
      await File('${dir.path}/graph.bin').writeAsBytes(graph);
    }
    await HazardMapStore.store(api, area);
    await File('${dir.path}/area.json').writeAsString(jsonEncode(area));
  }
}
