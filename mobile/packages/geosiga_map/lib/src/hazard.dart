import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// How a hazard layer affects routes (keputusan "Lapisan peta PVMBG").
enum HazardRole { avoid, penalty, show }

/// One PVMBG hazard layer as cached by the GEOSIGA server: 256 px Web
/// Mercator tiles at one zoom, shown exactly as published.
class HazardLayer {
  const HazardLayer({
    required this.key,
    required this.label,
    required this.role,
    required this.zoom,
    required this.tiles,
    required this.fetchedAt,
    required this.stale,
    this.legend,
  });

  final String key;
  final String label;
  final HazardRole role;
  final int zoom;

  /// PNG bytes per tile, keyed by [tileKey].
  final Map<int, Uint8List> tiles;
  final DateTime? fetchedAt;

  /// Older than the server's max age: never presented as current (8.4).
  final bool stale;
  final Uint8List? legend;

  static int tileKey(int x, int y) => x * 1000000 + y;

  /// Geographic bounds of tile [x], [y] at zoom [z].
  static LatLngBounds tileBounds(int z, int x, int y) {
    final n = math.pow(2, z);
    double lat(int ty) =>
        math.atan(_sinh(math.pi * (1 - 2 * ty / n))) * 180 / math.pi;
    return LatLngBounds(
      LatLng(lat(y), x / n * 360 - 180),
      LatLng(lat(y + 1), (x + 1) / n * 360 - 180),
    );
  }

  /// Tiles as map overlays, drawn under routes and markers.
  List<OverlayImage> overlays({double opacity = 0.6}) => [
    for (final e in tiles.entries)
      OverlayImage(
        bounds: tileBounds(zoom, e.key ~/ 1000000, e.key % 1000000),
        imageProvider: MemoryImage(e.value),
        opacity: opacity,
      ),
  ];

  /// Decodes tiles to straight RGBA for routing (main isolate; dart:ui).
  Future<HazardRaster?> raster() async {
    if (role == HazardRole.show) return null;
    final rgba = <int, Uint8List>{};
    for (final e in tiles.entries) {
      final codec = await ui.instantiateImageCodec(e.value);
      final image = (await codec.getNextFrame()).image;
      final data = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (image.width == 256 && image.height == 256 && data != null) {
        rgba[e.key] = data.buffer.asUint8List();
      }
      image.dispose();
    }
    return HazardRaster(key, zoom, rgba);
  }
}

double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;

/// Decoded tiles of one layer, plain data so it can go to a routing isolate.
class HazardRaster {
  const HazardRaster(this.key, this.zoom, this.rgba);

  final String key;
  final int zoom;
  final Map<int, Uint8List> rgba;

  /// Whether the stored tiles include [p]; outside them nothing is known.
  bool covers(LatLng p) {
    final (x, y, _, _) = _pixel(p);
    return rgba.containsKey(HazardLayer.tileKey(x, y));
  }

  /// Tile x, y and pixel x, y of [p].
  (int, int, int, int) _pixel(LatLng p) {
    final n = 1 << zoom;
    final fx = (p.longitude + 180) / 360 * n;
    final r = p.latitude * math.pi / 180;
    final fy = (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * n;
    return (
      fx.floor(),
      fy.floor(),
      ((fx - fx.floor()) * 256).floor().clamp(0, 255),
      ((fy - fy.floor()) * 256).floor().clamp(0, 255),
    );
  }

  /// Cost multiplier for travelling at [p]; 1 outside every zone.
  /// Colours are PVMBG's own legend (GetLegendGraphic), not our redrawing.
  double weightAt(LatLng p) {
    final (x, y, px, py) = _pixel(p);
    final tile = rgba[HazardLayer.tileKey(x, y)];
    if (tile == null) return 1;
    final o = (py * 256 + px) * 4;
    final red = tile[o], green = tile[o + 1], blue = tile[o + 2];
    if (tile[o + 3] < 96) return 1; // translucent 060x fills are ~128
    bool near(int r, int g, int b) =>
        (red - r).abs() + (green - g).abs() + (blue - b).abs() < 60;
    switch (key) {
      case 'krb':
        // Legend has two styles per level: 0701-0703 (solid) and 0601-0603
        // (dashed, translucent fill, used around Merapi); suffix = KRB level.
        if (near(255, 132, 151) || near(255, 50, 82)) return avoidWeight;
        if (near(255, 205, 222) || near(255, 155, 190)) return avoidWeight;
        if (near(255, 255, 102) || near(255, 255, 0)) return 2; // KRB I
        return 1;
      case 'rekomendasi':
        return avoidWeight; // every opaque pixel is inside a recommended zone
      case 'zkgt':
        if (near(255, 0, 255)) return 3; // Tinggi
        if (near(255, 255, 0)) return 1.5; // Menengah
        return 1;
      default:
        return 1;
    }
  }

  /// Routes detour up to this many times the in-zone distance, and someone
  /// already inside still gets the shortest way out.
  static const avoidWeight = 50.0;
}
