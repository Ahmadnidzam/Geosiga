import 'package:geolocator/geolocator.dart';

/// Current position, asking for permission if needed; null when the user
/// refuses, location services are off, or the platform fails (callers explain
/// this honestly instead of blocking).
Future<Position?> currentPosition() async {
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
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    ).catchError(
      (Object _) async => (await Geolocator.getLastKnownPosition())!,
    );
  } on Exception {
    return null;
  }
}
