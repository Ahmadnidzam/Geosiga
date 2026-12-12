import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga_map/geosiga_map.dart';

/// Builds a GSG1 file: nodes as (lat, lng) degrees, edges (a, b, metres, flags).
ByteData graph(List<(double, double)> nodes, List<(int, int, int, int)> edges) {
  final b = BytesBuilder()..add('GSG1'.codeUnits);
  final head = ByteData(8)
    ..setUint32(0, nodes.length, Endian.little)
    ..setUint32(4, edges.length, Endian.little);
  b.add(head.buffer.asUint8List());
  for (final (lat, lng) in nodes) {
    b.add(
      (ByteData(8)
            ..setInt32(0, (lat * 1e5).round(), Endian.little)
            ..setInt32(4, (lng * 1e5).round(), Endian.little))
          .buffer
          .asUint8List(),
    );
  }
  for (final (a, c, d, f) in edges) {
    b.add(
      (ByteData(12)
            ..setInt32(0, a, Endian.little)
            ..setInt32(4, c, Endian.little)
            ..setUint16(8, d, Endian.little)
            ..setUint8(10, f))
          .buffer
          .asUint8List(),
    );
  }
  return ByteData.sublistView(b.toBytes());
}

void main() {
  // 0 -- 1 -- 3   short way via 1 (footpath: walk only)
  //  \       /
  //   -- 2 --     long way via 2 (road)
  final g = RoadGraph.parse(
    graph(
      [(0, 0), (0, 0.01), (-0.01, 0.01), (0, 0.02)],
      [(0, 1, 1100, 1), (1, 3, 1100, 1), (0, 2, 1600, 7), (2, 3, 1600, 3)],
    ),
  );
  const from = LatLng(0, 0), to = LatLng(0, 0.02);

  test('walking takes the short footpath', () {
    final r = g.route(from, to)!;
    expect(r.metres, 2200);
    expect(r.points[1], const LatLng(0, 0.01));
  });

  test('roads closed to walkers are not used', () {
    final toll = RoadGraph.parse(graph([(0, 0), (0, 0.01)], [(0, 1, 1100, 6)]));
    expect(toll.route(from, const LatLng(0, 0.01)), isNull);
  });

  test('avoid zone forces the detour', () {
    final zone = [
      const LatLng(0.005, 0.005),
      const LatLng(0.005, 0.015),
      const LatLng(-0.005, 0.015),
      const LatLng(-0.005, 0.005),
    ];
    expect(g.route(from, to, avoid: [zone])!.metres, 3200);
  });

  test('straight-line hint names direction and distance', () {
    final s = StraightLine(from, to);
    expect(s.direction, 'timur');
    expect(s.describe(), contains('bukan rute'));
  });

  test('rejects foreign files', () {
    expect(() => RoadGraph.parse(ByteData(16)), throwsFormatException);
  });

  test('PVMBG zone colour makes the route go around, and is reported', () {
    // One zoom-12 tile at (0, 0); KRB III pink around node 1 only.
    final tile = Uint8List(256 * 256 * 4);
    for (var y = 0; y < 6; y++) {
      for (var x = 20; x < 40; x++) {
        tile.setAll((y * 256 + x) * 4, [255, 132, 151, 255]);
      }
    }
    final krb = HazardRaster('krb', 12, {
      HazardLayer.tileKey(2048, 2048): tile,
    });
    expect(krb.weightAt(const LatLng(0, 0.01)), HazardRaster.avoidWeight);
    expect(krb.weightAt(const LatLng(0, 0)), 1);
    // Merapi uses the dashed 060x legend style with translucent fills.
    for (final c in [
      [255, 50, 82, 153],
      [255, 155, 189, 128],
    ]) {
      final t = Uint8List.fromList([for (var i = 0; i < 256 * 256; i++) ...c]);
      final r = HazardRaster('krb', 12, {HazardLayer.tileKey(2048, 2047): t});
      expect(
        r.weightAt(const LatLng(0.0001, 0.0001)),
        HazardRaster.avoidWeight,
      );
    }

    final w = g.weights([krb]);
    final r = g.route(from, to, weights: w)!;
    expect(r.metres, 3200); // detour via node 2, real length not weighted
    expect(r.zoneMetres, 0);

    // Starting inside the zone still finds the way out, and says so.
    final out = g.route(const LatLng(0, 0.01), to, weights: w)!;
    expect(out.zoneMetres, greaterThan(0));
  });

  test('safe point: first road node outside the zone plus 500 m by road', () {
    // A straight road east, nodes every 300 m; zone covers nodes 0-2.
    final line = RoadGraph.parse(
      graph(
        [for (var i = 0; i < 8; i++) (0.0, i * 0.0027)],
        [for (var i = 0; i < 7; i++) (i, i + 1, 300, 7)],
      ),
    );
    final danger = Uint8List(8)..setAll(0, [1, 1, 1]);
    final r = line.safePoint(const LatLng(0, 0), danger)!;
    // Node 3 is 300 m from the zone, node 4 is 600 m: the first beyond 500 m.
    expect(r.points.last, const LatLng(0, 0.0108));
    expect(r.metres, 1200);

    // Already 600 m clear of the zone: the safe point is where the user is.
    expect(line.safePoint(const LatLng(0, 0.0108), danger)!.metres, 0);
    // No zone data: nothing to compute.
    expect(line.safePoint(const LatLng(0, 0), Uint8List(8)), isNull);
  });

  test('a node without stored zone tiles is never safe', () {
    final g = RoadGraph.parse(
      graph([(0.01, 0.01), (0.01, 0.02)], [(0, 1, 1100, 7)]),
    );
    final clear = HazardRaster('krb', 12, {
      HazardLayer.tileKey(2048, 2047): Uint8List(256 * 256 * 4),
    });
    expect(g.dangerMask([clear]), [0, 0]);
    expect(g.dangerMask([const HazardRaster('krb', 12, {})]), [1, 1]);
  });

  test('turn-by-turn steps from the route shape', () {
    final r = RouteResult(
      points: const [LatLng(0, 0), LatLng(0, 0.005), LatLng(0.005, 0.005)],
      metres: 1100,
    );
    final steps = routeSteps(r, destination: 'Balai Desa');
    expect(steps.map((s) => s.turn), [Turn.start, Turn.left, Turn.arrive]);
    expect(steps.first.text, 'Mulai ke arah timur');
    expect(steps.last.text, 'Tiba di Balai Desa');
    expect(fmtMetres(steps.first.metres), '560 m');
    expect(fmtMetres(1430), '1,4 km');
  });
}
