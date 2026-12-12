import 'package:flutter/material.dart';

import 'dev/uji_perangkat.dart';

/// Device test entrypoint for alert tiers and Indonesian speech: `flutter run -t lib/main_uji.dart`.
/// Not part of the citizen-facing app.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(title: 'GEOSIGA Uji', home: UjiPerangkatPage()));
}
