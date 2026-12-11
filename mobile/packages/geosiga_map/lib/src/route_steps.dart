import 'package:latlong2/latlong.dart';

import 'road_graph.dart';

enum Turn {
  start,
  straight,
  slightLeft,
  left,
  sharpLeft,
  slightRight,
  right,
  sharpRight,
  uTurn,
  arrive,
}

/// One instruction: what to do at [at], then how far to go.
class RouteStep {
  const RouteStep(this.turn, this.at, this.metres, this.text);

  final Turn turn;
  final LatLng at;

  /// Distance to the next instruction.
  final double metres;
  final String text;
}

const _distance = Distance();

/// Turn-by-turn steps from the route shape. The offline graph has no street
/// names, so steps say direction and distance only.
List<RouteStep> routeSteps(RouteResult r, {String destination = 'tujuan'}) {
  final pts = r.points;
  if (pts.length < 2) return const [];
  // Bearing measured over ~25 m either side, so road wiggles are not turns.
  LatLng walk(int i, int dir) {
    var j = i, d = 0.0;
    while (j + dir >= 0 && j + dir < pts.length && d < 25) {
      d += _distance(pts[j], pts[j + dir]);
      j += dir;
    }
    return pts[j];
  }

  final stops = <(Turn, int)>[(Turn.start, 0)];
  var sinceLast = 0.0;
  for (var i = 1; i < pts.length - 1; i++) {
    sinceLast += _distance(pts[i - 1], pts[i]);
    final inB = _distance.bearing(walk(i, -1), pts[i]);
    final outB = _distance.bearing(pts[i], walk(i, 1));
    final delta = ((outB - inB + 540) % 360) - 180; // -180..180, + = right
    final turn = _turn(delta);
    if (turn != Turn.straight && sinceLast >= 20) {
      stops.add((turn, i));
      sinceLast = 0;
    }
  }
  stops.add((Turn.arrive, pts.length - 1));

  final steps = <RouteStep>[];
  for (var k = 0; k < stops.length; k++) {
    final (turn, i) = stops[k];
    var metres = 0.0;
    if (k + 1 < stops.length) {
      for (var j = i; j < stops[k + 1].$2; j++) {
        metres += _distance(pts[j], pts[j + 1]);
      }
    }
    final text = switch (turn) {
      Turn.start =>
        'Mulai ke arah ${_compass(_distance.bearing(pts[0], walk(0, 1)))}',
      Turn.arrive => 'Tiba di $destination',
      _ => _turnText[turn]!,
    };
    steps.add(RouteStep(turn, pts[i], metres, text));
  }
  return steps;
}

Turn _turn(double d) {
  final a = d.abs();
  // Bends under 60° on the same road are not instructions (mountain roads
  // would otherwise say "serong" every 100 m).
  if (a < 60) return Turn.straight;
  if (a > 160) return Turn.uTurn;
  if (d > 0) {
    return a < 60 ? Turn.slightRight : (a < 125 ? Turn.right : Turn.sharpRight);
  }
  return a < 60 ? Turn.slightLeft : (a < 125 ? Turn.left : Turn.sharpLeft);
}

const _turnText = {
  Turn.straight: 'Lurus',
  Turn.slightLeft: 'Serong ke kiri',
  Turn.left: 'Belok kiri',
  Turn.sharpLeft: 'Belok tajam ke kiri',
  Turn.slightRight: 'Serong ke kanan',
  Turn.right: 'Belok kanan',
  Turn.sharpRight: 'Belok tajam ke kanan',
  Turn.uTurn: 'Putar balik',
};

String _compass(double bearing) {
  const names = [
    'utara',
    'timur laut',
    'timur',
    'tenggara',
    'selatan',
    'barat daya',
    'barat',
    'barat laut',
  ];
  return names[(((bearing + 360) % 360 + 22.5) ~/ 45) % 8];
}

/// "350 m" or "1,4 km".
String fmtMetres(double m) => m < 1000
    ? '${(m / 10).round() * 10} m'
    : '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
