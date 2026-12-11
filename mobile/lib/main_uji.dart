import 'package:flutter/material.dart';

import 'dev/uji_perangkat.dart';

/// Device test entrypoint for U-03 and U-04: `flutter run -t lib/main_uji.dart`.
/// Not part of the citizen-facing app.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(title: 'GEOSIGA Uji', home: UjiPerangkatPage()));
}
