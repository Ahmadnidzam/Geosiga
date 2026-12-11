import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';

/// Manual region choice for users who decline: nothing is sent to the server.
class RegionPage extends StatefulWidget {
  const RegionPage({super.key, required this.api, required this.session});

  final GeosigaApi api;
  final DeviceSession session;

  @override
  State<RegionPage> createState() => _RegionPageState();
}

class _RegionPageState extends State<RegionPage> {
  late final Future<Payload> _regions = widget.api.load('regions');

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pilih wilayah')),
      body: FutureBuilder<Payload>(
        future: _regions,
        builder: (context, snap) {
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Daftar wilayah tidak tersedia. Periksa koneksi lalu buka lagi.',
                style: t.bodyLarge,
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final regions = ((snap.data!.body['regions'] as List?) ?? [])
              .cast<Map<String, dynamic>>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Peringatan untuk wilayah ini tampil saat aplikasi dibuka. Tanpa persetujuan, HP ini tidak menerima notifikasi otomatis.',
                style: t.bodyLarge,
              ),
              const SizedBox(height: 12),
              for (final r in regions)
                Card(
                  child: ListTile(
                    minVerticalPadding: 14,
                    title: Text('${r['name']}', style: t.titleMedium),
                    subtitle: Text('${r['province']}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await widget.session.decline(
                        '${r['slug']}',
                        '${r['name']}',
                      );
                      if (context.mounted) Navigator.of(context).pop(true);
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
