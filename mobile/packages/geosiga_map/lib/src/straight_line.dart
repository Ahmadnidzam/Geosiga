import 'package:latlong2/latlong.dart';

/// Fallback when no road route exists: direction and distance only (not a route).
class StraightLine {
  StraightLine(LatLng from, LatLng to)
    : metres = const Distance().as(LengthUnit.Meter, from, to),
      bearing = (const Distance().bearing(from, to) + 360) % 360;

  final double metres;
  final double bearing;

  String get direction => const [
    'utara',
    'timur laut',
    'timur',
    'tenggara',
    'selatan',
    'barat daya',
    'barat',
    'barat laut',
  ][((bearing + 22.5) % 360 ~/ 45)];

  String describe() =>
      'Arah $direction sejauh ${metres >= 1000 ? '${(metres / 1000).toStringAsFixed(1)} km' : '${metres.round()} m'} '
      '(garis lurus, bukan rute; ikuti jalan dan arahan petugas).';
}
