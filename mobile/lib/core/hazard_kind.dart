import 'package:flutter/material.dart';

/// Labels and icons of the alert categories, shared by every page (UI-07).
enum HazardKind {
  volcano('volcano', 'Gunung api', Icons.volcano),
  earthquake('earthquake', 'Gempa bumi', Icons.vibration),
  groundMovement('ground_movement', 'Gerakan tanah', Icons.landslide),
  weather('weather', 'Cuaca', Icons.thunderstorm);

  const HazardKind(this.key, this.label, this.icon);

  final String key;
  final String label;
  final IconData icon;

  static HazardKind of(Object? key) =>
      values.firstWhere((k) => k.key == key, orElse: () => volcano);
}
