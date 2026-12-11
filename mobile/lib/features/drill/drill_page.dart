import 'package:flutter/material.dart';

import '../action/action_page.dart';

/// Training mode (MB-08). Scenarios are made up and every screen they open is
/// labelled SIMULASI; nothing here is sent to the server or shown as real.
class DrillPage extends StatelessWidget {
  const DrillPage({super.key});

  static const _scenarios = [
    ('volcano', 1, 'Latihan: gunung api meningkat', null),
    ('volcano', 2, 'Latihan: gunung api siaga', null),
    ('volcano', 3, 'Latihan: gunung api darurat', null),
    ('earthquake', 1, 'Latihan: gempa dirasakan', null),
    ('ground_movement', 2, 'Latihan: gerakan tanah', null),
    ('weather', 2, 'Latihan: hujan lebat', null),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('SIMULASI · Latihan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Berlatih langkah dan rute evakuasi tanpa bencana sungguhan. Status pada latihan tidak berasal dari MAGMA atau BMKG.',
            style: t.bodyLarge,
          ),
          const SizedBox(height: 8),
          for (final (kind, tier, title, _) in _scenarios)
            Card(
              child: ListTile(
                minVerticalPadding: 14,
                leading: const Icon(Icons.school_outlined),
                title: Text(title, style: t.titleMedium),
                subtitle: Text(['', 'Perhatian', 'Bersiap', 'Darurat'][tier]),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ActionPage(
                      simulation: true,
                      alert: {
                        'id': 'simulasi-$kind-$tier',
                        'kind': kind,
                        'tier': tier,
                        'title': 'SIMULASI · $title',
                        'source': 'SIMULASI',
                        'published_at': DateTime.now().toIso8601String(),
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
