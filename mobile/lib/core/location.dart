import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Debug builds only: `--dart-define=GEOSIGA_DEV_LOCATION=lat,lon` pins the
/// position to test what a user inside a hazard zone sees. Ignored in release.
const _devLocation = String.fromEnvironment('GEOSIGA_DEV_LOCATION');

/// True when the debug location pin is in use (live GPS is then ignored).
bool get devLocationActive => kDebugMode && _devLocation.isNotEmpty;

Position? _devPosition() {
  if (!kDebugMode || _devLocation.isEmpty) return null;
  final p = _devLocation.split(',').map(double.parse).toList();
  return Position(
    latitude: p[0],
    longitude: p[1],
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

/// Current position, asking for permission if needed; null when the user
/// refuses, location services are off, or the platform fails (callers explain
/// this honestly instead of blocking).
Future<Position?> currentPosition() async {
  final dev = _devPosition();
  if (dev != null) return dev;
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return null;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on Exception {
      // Null on a phone that has never had a fix.
      return await Geolocator.getLastKnownPosition();
    }
  } on Exception {
    return null;
  }
}
