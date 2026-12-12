import 'package:flutter/material.dart';

import '../../core/evac_package.dart';
import '../../core/geosiga_api.dart';
import '../../core/theme.dart';
import '../action/action_page.dart';

/// Training mode (MB-08). Scenarios are made up and every screen they open is
/// labelled SIMULASI. Zones, roads and guides are the real ones of Magelang,
/// downloaded at the start, with the user placed inside the Merapi zone.
class DrillPage extends StatefulWidget {
  const DrillPage({super.key, required this.api});

  final GeosigaApi api;

  @override
  State<DrillPage> createState() => _DrillPageState();
}

class _DrillPageState extends State<DrillPage> {
  bool _loading = false;
  String? _problem;

  /// One per alert the server can raise (AlertRules). A quake reaches tier 3
  /// only for tsunami potential.
  static const _scenarios = [
    ('volcano', 1, 'Latihan: gunung api meningkat'),
    ('volcano', 2, 'Latihan: gunung api siaga'),
    ('volcano', 3, 'Latihan: gunung api darurat'),
    ('earthquake', 1, 'Latihan: gempa dirasakan'),
    ('earthquake', 3, 'Latihan: gempa berpotensi tsunami'),
    ('ground_movement', 2, 'Latihan: gerakan tanah'),
    ('weather', 1, 'Latihan: hujan lebat'),
    ('weather', 2, 'Latihan: hujan lebat, bersiap mengungsi'),
  ];

  Future<void> _start(String kind, int tier, String title) async {
    setState(() {
      _loading = true;
      _problem = null;
    });
    final alert = {
      'id': 'simulasi-$kind-$tier',
      'kind': kind,
      'tier': tier,
      'title': 'SIMULASI · $title',
      'source': 'SIMULASI',
      'published_at': DateTime.now().toIso8601String(),
    };
    try {
      final package = await EvacPackage.forDrill(widget.api, alert);
      if (!mounted) return;
      setState(() => _loading = false);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ActionPage(alert: alert, drill: package),
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _problem = 'Simulasi perlu internet. $e';
      });
    }
  }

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
          Text(
            'Anda ditempatkan di lereng Merapi, Kabupaten Magelang, di dalam KRB III menurut peta PVMBG. '
            'Peta zona, jalan, dan arahannya asli. Latihan tsunami hanya berisi langkah, tanpa rute. Perlu internet.',
            style: t.bodyMedium,
          ),
          if (_loading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(
                liveRegion: true,
                child: Column(
                  children: [
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    Text(
                      'Menyiapkan peta dan arahan latihan...',
                      style: t.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          if (_problem != null)
            Card(
              color: Palette.dangerWash,
              child: ListTile(
                leading: const Icon(Icons.wifi_off, color: Palette.danger),
                title: Text(_problem!),
              ),
            ),
          const SizedBox(height: 8),
          for (final (kind, tier, title) in _scenarios)
            Card(
              child: ListTile(
                minVerticalPadding: 14,
                leading: const Icon(Icons.school_outlined),
                title: Text(title, style: t.titleMedium),
                subtitle: Text(['', 'Perhatian', 'Bersiap', 'Darurat'][tier]),
                trailing: const Icon(Icons.chevron_right),
                onTap: _loading ? null : () => _start(kind, tier, title),
              ),
            ),
        ],
      ),
    );
  }
}
