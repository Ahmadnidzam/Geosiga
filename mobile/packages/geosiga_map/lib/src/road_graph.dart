import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:latlong2/latlong.dart';

import 'hazard.dart';

/// A computed route along OSM roads.
class RouteResult {
  const RouteResult({
    required this.points,
    required this.metres,
    this.zoneMetres = 0,
  });

  final List<LatLng> points;
  final double metres;

  /// Length still inside an avoided zone (KRB II/III, recommended zone):
  /// 0 when the route stays out; >0 only when no other road exists, e.g.
  /// the user starts inside a zone.
  final double zoneMetres;

  /// Rough travel time, walking 4.5 km/h.
  Duration get duration => Duration(seconds: (metres / 1.25).round());
}

/// Road graph from `magelang_graph.bin` (format in tools/map-assets/build_magelang.py).
/// Routes are computed on the device with A*, so they work without signal.
class RoadGraph {
  RoadGraph._(
    this._lat,
    this._lng,
    this._start,
    this._to,
    this._metres,
    this._walk,
  );

  final Int32List _lat, _lng; // e5 degrees
  final Int32List
  _start; // CSR: neighbours of node i are _to[_start[i] .. _start[i+1])
  final Int32List _to;
  final Uint16List _metres;
  final Uint8List _walk; // 1 when people may walk the half-edge

  int get nodeCount => _lat.length;

  factory RoadGraph.parse(ByteData data) {
    if (data.lengthInBytes < 12 ||
        String.fromCharCodes(data.buffer.asUint8List(data.offsetInBytes, 4)) !=
            'GSG1') {
      throw const FormatException('Not a GEOSIGA road graph file');
    }
    final n = data.getUint32(4, Endian.little);
    final m = data.getUint32(8, Endian.little);
    final lat = Int32List(n), lng = Int32List(n);
    var o = 12;
    for (var i = 0; i < n; i++, o += 8) {
      lat[i] = data.getInt32(o, Endian.little);
      lng[i] = data.getInt32(o + 4, Endian.little);
    }
    final edgeBase = o;
    final degree = Int32List(n + 1);
    for (var e = 0; e < m; e++) {
      final p = edgeBase + e * 12;
      degree[data.getInt32(p, Endian.little)]++;
      degree[data.getInt32(p + 4, Endian.little)]++;
    }
    final start = Int32List(n + 1);
    for (var i = 0; i < n; i++) {
      start[i + 1] = start[i] + degree[i];
    }
    final fill = Int32List.fromList(start);
    final to = Int32List(2 * m),
        metres = Uint16List(2 * m),
        walk = Uint8List(2 * m);
    for (var e = 0; e < m; e++) {
      final p = edgeBase + e * 12;
      final a = data.getInt32(p, Endian.little),
          b = data.getInt32(p + 4, Endian.little);
      final d = data.getUint16(p + 8, Endian.little), f = data.getUint8(p + 10);
      for (final (from, dest) in [(a, b), (b, a)]) {
        final k = fill[from]++;
        to[k] = dest;
        metres[k] = d;
        walk[k] = f & 1;
      }
    }
    return RoadGraph._(lat, lng, start, to, metres, walk);
  }

  LatLng point(int i) => LatLng(_lat[i] / 1e5, _lng[i] / 1e5);

  /// Nearest node touching an edge open to walkers (linear scan:
  /// ~1e6 ops, fine once per route).
  int nearest(LatLng p) {
    final usable = Uint8List(_lat.length);
    for (var u = 0; u < _lat.length; u++) {
      for (var e = _start[u]; e < _start[u + 1]; e++) {
        if (_walk[e] == 1) usable[u] = usable[_to[e]] = 1;
      }
    }
    final la = (p.latitude * 1e5).round(), lo = (p.longitude * 1e5).round();
    final k = math.cos(p.latitude * math.pi / 180);
    var best = -1;
    var bestD = double.infinity;
    for (var i = 0; i < _lat.length; i++) {
      if (usable[i] == 0) continue;
      final dy = (_lat[i] - la).toDouble(), dx = (_lng[i] - lo) * k;
      final d = dx * dx + dy * dy;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  /// Cost multiplier per node from PVMBG hazard rasters (1 = no zone).
  Float32List weights(List<HazardRaster> hazards) {
    final w = Float32List(_lat.length)..fillRange(0, _lat.length, 1);
    if (hazards.isEmpty) return w;
    for (var i = 0; i < _lat.length; i++) {
      final p = point(i);
      for (final h in hazards) {
        final v = h.weightAt(p);
        if (v > w[i]) w[i] = v;
      }
    }
    return w;
  }

  /// A* from [from] to [to]; edges touching [avoid] polygons are skipped and
  /// edges in hazard zones cost [weights] times their length, so routes go
  /// around zones whenever a road allows it.
  /// Returns null when no road path exists (caller shows a straight-line hint).
  RouteResult? route(
    LatLng from,
    LatLng to, {
    List<List<LatLng>> avoid = const [],
    Float32List? weights,
  }) {
    final s = nearest(from), t = nearest(to);
    if (s < 0 || t < 0) return null;
    final w = weights;
    final blocked = Uint8List(_lat.length);
    if (avoid.isNotEmpty) {
      for (var i = 0; i < _lat.length; i++) {
        final p = point(i);
        if (avoid.any((poly) => _inside(p, poly))) blocked[i] = 1;
      }
      blocked[s] =
          0; // the user may already stand inside a zone and must be able to leave it
    }

    final g = Float64List(_lat.length)
      ..fillRange(0, _lat.length, double.infinity);
    final prev = Int32List(_lat.length)..fillRange(0, _lat.length, -1);
    final closed = Uint8List(_lat.length);
    final heap = _Heap();
    final target = point(t);
    double h(int i) => _metres2(point(i), target);
    g[s] = 0;
    heap.push(s, h(s));
    while (heap.isNotEmpty) {
      final u = heap.pop();
      if (u == t) break;
      if (closed[u] == 1) continue;
      closed[u] = 1;
      for (var e = _start[u]; e < _start[u + 1]; e++) {
        final v = _to[e];
        if (_walk[e] == 0 || blocked[v] == 1 || closed[v] == 1) continue;
        final cost = g[u] + _metres[e] * (w == null ? 1 : math.max(w[u], w[v]));
        if (cost < g[v]) {
          g[v] = cost;
          prev[v] = u;
          heap.push(v, cost + h(v));
        }
      }
    }
    if (g[t].isInfinite) return null;
    return _result(prev, t, w);
  }

  RouteResult _result(Int32List prev, int t, Float32List? w) {
    final path = <LatLng>[];
    var metres = 0.0, zone = 0.0;
    for (var v = t; v != -1; v = prev[v]) {
      path.add(point(v));
      final u = prev[v];
      if (u == -1) continue;
      for (var e = _start[u]; e < _start[u + 1]; e++) {
        if (_to[e] != v) continue;
        metres += _metres[e];
        if (w != null && math.max(w[u], w[v]) >= HazardRaster.avoidWeight) {
          zone += _metres[e];
        }
        break;
      }
    }
    return RouteResult(
      points: path.reversed.toList(),
      metres: metres,
      zoneMetres: zone,
    );
  }

  /// Nearest safe point by road (keputusan "Tujuan evakuasi"), computed here,
  /// offline, without API or AI: the first road node, in the same weighted
  /// cost order as [route], that lies outside every zone in [danger] (1 =
  /// inside a PVMBG zone) and more than [buffer] metres by road from it.
  /// Null when there is no zone data or no reachable safe node.
  RouteResult? safePoint(
    LatLng from,
    Uint8List danger, {
    Float32List? weights,
    double buffer = 500,
  }) {
    final s = nearest(from);
    if (s < 0 || !danger.contains(1)) return null;
    final n = _lat.length;

    // Road distance from the nearest zone node, explored only up to [buffer].
    final near = Float64List(n)..fillRange(0, n, double.infinity);
    final heap = _Heap();
    for (var i = 0; i < n; i++) {
      if (danger[i] == 1) {
        near[i] = 0;
        heap.push(i, 0);
      }
    }
    while (heap.isNotEmpty) {
      final u = heap.pop();
      for (var e = _start[u]; e < _start[u + 1]; e++) {
        final v = _to[e], d = near[u] + _metres[e];
        if (d <= buffer && d < near[v]) {
          near[v] = d;
          heap.push(v, d);
        }
      }
    }

    // Dijkstra from the user until the first safe node.
    final g = Float64List(n)..fillRange(0, n, double.infinity);
    final prev = Int32List(n)..fillRange(0, n, -1);
    final closed = Uint8List(n);
    g[s] = 0;
    heap.push(s, 0);
    while (heap.isNotEmpty) {
      final u = heap.pop();
      if (closed[u] == 1) continue;
      closed[u] = 1;
      if (near[u].isInfinite) return _result(prev, u, weights);
      for (var e = _start[u]; e < _start[u + 1]; e++) {
        final v = _to[e];
        if (_walk[e] == 0 || closed[v] == 1) continue;
        final k = weights == null ? 1.0 : math.max(weights[u], weights[v]);
        final cost = g[u] + _metres[e] * k;
        if (cost < g[v]) {
          g[v] = cost;
          prev[v] = u;
          heap.push(v, cost);
        }
      }
    }
    return null;
  }

  /// Node mask: 1 where any of [zones] marks the node (weight above 1), or
  /// where one has no stored tile: unknown ground is never called safe.
  Uint8List dangerMask(List<HazardRaster> zones) {
    final m = Uint8List(_lat.length);
    for (var i = 0; i < _lat.length; i++) {
      final p = point(i);
      if (zones.any((z) => !z.covers(p) || z.weightAt(p) > 1)) m[i] = 1;
    }
    return m;
  }

  /// Safe point and routes to [targets] in one background isolate (graph
  /// parsed and rasters sampled once). [safeZones] are the zones a safe
  /// point must be outside of; empty means no safe point is computed.
  static Future<({RouteResult? safe, List<RouteResult?> routes})>
  planInBackground(
    ByteData graph,
    LatLng from,
    List<LatLng> targets, {
    List<HazardRaster> hazards = const [],
    List<HazardRaster> safeZones = const [],
    double buffer = 500,
  }) => Isolate.run(() {
    final g = RoadGraph.parse(graph);
    final w = hazards.isEmpty ? null : g.weights(hazards);
    return (
      safe: safeZones.isEmpty
          ? null
          : g.safePoint(
              from,
              g.dangerMask(safeZones),
              weights: w,
              buffer: buffer,
            ),
      routes: [for (final t in targets) g.route(from, t, weights: w)],
    );
  });

  /// Parse and route in a background isolate so the UI never freezes.
  static Future<RouteResult?> routeInBackground(
    ByteData graph,
    LatLng from,
    LatLng to, {
    List<List<LatLng>> avoid = const [],
    List<HazardRaster> hazards = const [],
  }) async => (await routeManyInBackground(
    graph,
    from,
    [to],
    avoid: avoid,
    hazards: hazards,
  )).first;

  /// Routes to several destinations in one isolate (graph parsed and zone
  /// weights sampled once), for choosing the best assembly point.
  static Future<List<RouteResult?>> routeManyInBackground(
    ByteData graph,
    LatLng from,
    List<LatLng> targets, {
    List<List<LatLng>> avoid = const [],
    List<HazardRaster> hazards = const [],
  }) => Isolate.run(() {
    final g = RoadGraph.parse(graph);
    final w = hazards.isEmpty ? null : g.weights(hazards);
    return [
      for (final t in targets) g.route(from, t, avoid: avoid, weights: w),
    ];
  });
}

/// Great-circle distance in metres (admissible A* heuristic).
double _metres2(LatLng a, LatLng b) =>
    const Distance().as(LengthUnit.Meter, a, b);

bool _inside(LatLng p, List<LatLng> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i], b = poly[j];
    if ((a.latitude > p.latitude) != (b.latitude > p.latitude) &&
        p.longitude <
            (b.longitude - a.longitude) *
                    (p.latitude - a.latitude) /
                    (b.latitude - a.latitude) +
                a.longitude) {
      inside = !inside;
    }
  }
  return inside;
}

/// Binary min-heap of (node, priority); stale entries are skipped by the caller.
class _Heap {
  final _node = <int>[];
  final _key = <double>[];

  bool get isNotEmpty => _node.isNotEmpty;

  void push(int n, double k) {
    _node.add(n);
    _key.add(k);
    var i = _node.length - 1;
    while (i > 0) {
      final p = (i - 1) >> 1;
      if (_key[p] <= _key[i]) break;
      _swap(i, p);
      i = p;
    }
  }

  int pop() {
    final top = _node.first;
    final lastN = _node.removeLast(), lastK = _key.removeLast();
    if (_node.isNotEmpty) {
      _node[0] = lastN;
      _key[0] = lastK;
      var i = 0;
      while (true) {
        final l = 2 * i + 1, r = l + 1;
        var m = i;
        if (l < _node.length && _key[l] < _key[m]) m = l;
        if (r < _node.length && _key[r] < _key[m]) m = r;
        if (m == i) break;
        _swap(i, m);
        i = m;
      }
    }
    return top;
  }

  void _swap(int a, int b) {
    final n = _node[a], k = _key[a];
    _node[a] = _node[b];
    _key[a] = _key[b];
    _node[b] = n;
    _key[b] = k;
  }
}

/// Metres from [p] to the nearest place on the line through [path], not just
/// its corners: straight roads can be hundreds of metres between nodes.
double distanceToPath(LatLng p, List<LatLng> path) {
  const perDeg = 111320.0;
  final k = math.cos(p.latitude * math.pi / 180) * perDeg;
  var best = double.infinity;
  for (var i = 0; i < path.length; i++) {
    final a = path[i], b = path[math.min(i + 1, path.length - 1)];
    final ax = (a.longitude - p.longitude) * k;
    final ay = (a.latitude - p.latitude) * perDeg;
    final dx = (b.longitude - a.longitude) * k;
    final dy = (b.latitude - a.latitude) * perDeg;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0 ? 0.0 : (-(ax * dx + ay * dy) / len2).clamp(0.0, 1.0);
    final x = ax + t * dx, y = ay + t * dy;
    best = math.min(best, math.sqrt(x * x + y * y));
  }
  return best;
}

/// Whether [p] has not set off yet: nothing on [path] is nearer than its start.
bool beforeRoute(LatLng p, List<LatLng> path) =>
    distanceToPath(p, path) > distanceToPath(p, [path.first]) - 1;
