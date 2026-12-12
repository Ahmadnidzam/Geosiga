import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:geosiga_map/geosiga_map.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'geosiga_api.dart';

/// PVMBG hazard tiles on the phone (MB-14), part of the evacuation package:
/// downloaded from the GEOSIGA server (never from PVMBG directly) while there
/// is signal, shown and used for routes offline.
class HazardMapStore {
  static const _key = 'hazard_map';

  /// [scope] keeps the drill's Merapi zones apart from the user's own area.
  static Future<Directory> _dir(String scope) async => Directory(
    '${(await getApplicationSupportDirectory()).path}/hazard$scope',
  );

  /// Stored meta: tiles range, layers with label/role/fetched_at/stale, source.
  static Future<Map<String, dynamic>?> meta({String scope = ''}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs
        .reload(); // the push handler may have saved from another isolate
    final raw = prefs.getString('$_key$scope');
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  /// Layers with their tile images, read from storage.
  static Future<List<HazardLayer>> load({String scope = ''}) async {
    final m = await meta(scope: scope);
    if (m == null) return const [];
    final dir = await _dir(scope);
    final range = m['tiles'] as Map<String, dynamic>;
    final z = range['zoom'] as int;
    final layers = <HazardLayer>[];
    for (final l
        in ((m['layers'] as List?) ?? []).cast<Map<String, dynamic>>()) {
      final key = '${l['key']}';
      final tiles = <int, Uint8List>{};
      for (var x = range['x_min'] as int; x <= (range['x_max'] as int); x++) {
        for (var y = range['y_min'] as int; y <= (range['y_max'] as int); y++) {
          final f = File('${dir.path}/$key/$z/$x/$y.png');
          if (f.existsSync()) {
            tiles[HazardLayer.tileKey(x, y)] = f.readAsBytesSync();
          }
        }
      }
      final legend = File('${dir.path}/$key/legend.png');
      layers.add(
        HazardLayer(
          key: key,
          label: '${l['label']}',
          role: HazardRole.values.byName('${l['role']}'),
          zoom: z,
          tiles: tiles,
          fetchedAt: DateTime.tryParse('${l['fetched_at']}'),
          stale: l['stale'] == true,
          legend: legend.existsSync() ? legend.readAsBytesSync() : null,
        ),
      );
    }
    return layers;
  }

  /// Downloads layers whose server copy changed. Never throws: on failure the
  /// previous tiles stay, labelled with their own time. Returns whether the
  /// stored copy now matches the server.
  static Future<bool> refresh(
    GeosigaApi api,
    String slug, {
    String scope = '',
  }) async {
    try {
      await store(
        api,
        await api.send('GET', 'regions/$slug/hazard-map'),
        scope: scope,
      );
      return true;
    } on Object {
      return false; // keep what is stored
    }
  }

  /// Saves the tiles described by [next] (tiles range + layers); throws when
  /// any tile is missing, so a partly downloaded zone is never used.
  static Future<void> store(
    GeosigaApi api,
    Map<String, dynamic> next, {
    String scope = '',
  }) async {
    final old = await meta(scope: scope);
    final oldTimes = {
      for (final l
          in ((old?['layers'] as List?) ?? []).cast<Map<String, dynamic>>())
        '${l['key']}': '${l['fetched_at']}',
    };
    final dir = await _dir(scope);
    final range = next['tiles'] as Map<String, dynamic>;
    final z = range['zoom'] as int;
    for (final l
        in ((next['layers'] as List?) ?? []).cast<Map<String, dynamic>>()) {
      final key = '${l['key']}';
      if (oldTimes[key] == '${l['fetched_at']}' &&
          old?['tiles'].toString() == range.toString()) {
        continue;
      }
      for (var x = range['x_min'] as int; x <= (range['x_max'] as int); x++) {
        for (var y = range['y_min'] as int; y <= (range['y_max'] as int); y++) {
          final f = File('${dir.path}/$key/$z/$x/$y.png');
          await f.parent.create(recursive: true);
          await f.writeAsBytes(await api.bytes('hazard-map/$key/$z/$x/$y.png'));
        }
      }
      await File(
        '${dir.path}/$key/legend.png',
      ).writeAsBytes(await api.bytes('hazard-map/$key/legend.png'));
    }
    await (await SharedPreferences.getInstance()).setString(
      '$_key$scope',
      jsonEncode({'tiles': next['tiles'], 'layers': next['layers']}),
    );
  }
}
