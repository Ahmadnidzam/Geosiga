import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geosiga/core/location.dart';

/// Location is on and allowed, but the fix fails (for example the user
/// declined Google's "Location Accuracy" prompt).
class _NoFix extends GeolocatorPlatform {
  _NoFix(this.last);

  final Position? last;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) =>
      Future.error(const LocationServiceDisabledException());

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => last;
}

void main() {
  test('a failed fix without a last known position gives null', () async {
    GeolocatorPlatform.instance = _NoFix(null);
    expect(await currentPosition(), isNull);
  });

  test('a failed fix falls back to the last known position', () async {
    final last = Position(
      latitude: -7.58,
      longitude: 110.29,
      timestamp: DateTime(2026),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
    GeolocatorPlatform.instance = _NoFix(last);
    expect(await currentPosition(), last);
  });
}
