import 'package:flutter/material.dart';

void main() {
  runApp(const GeosigaApp());
}

/// Root widget. Features (home, action popup, assistant, education,
/// simulation) are added under lib/features/ per plan/struktur-folder.md.
class GeosigaApp extends StatelessWidget {
  const GeosigaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GEOSIGA',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
      ),
      home: const Scaffold(
        body: Center(child: Text('GEOSIGA')),
      ),
    );
  }
}
