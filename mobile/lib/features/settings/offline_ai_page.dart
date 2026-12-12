import 'package:flutter/material.dart';

import '../assistant/offline_model_card.dart';

/// Pengaturan → AI offline (UI-06): the only place that shows the offline
/// model's status, download progress and controls.
class OfflineAiPage extends StatelessWidget {
  const OfflineAiPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI offline')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: const [OfflineModelCard()],
    ),
  );
}
