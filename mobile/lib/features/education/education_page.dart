import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/geosiga_api.dart';
import '../../core/open_link.dart';
import '../../core/theme.dart';

/// Education from the local pemda (MB-09). Opening the list also stores every
/// material's text so it can be read offline later.
class EducationPage extends StatefulWidget {
  const EducationPage({super.key, required this.api});

  final GeosigaApi api;

  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  late Future<Payload> _list = _load();

  Future<Payload> _load() async {
    final p = await widget.api.load('education');
    if (!p.offline) {
      for (final m
          in ((p.body['materials'] as List?) ?? [])
              .cast<Map<String, dynamic>>()) {
        await widget.api
            .load('education/${m['id']}')
            .catchError((Object _) => p);
      }
    }
    return p;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Edukasi')),
      body: RefreshIndicator(
        onRefresh: () async {
          final next = _load();
          setState(() => _list = next);
          await next.catchError(
            (Object _) =>
                Payload(const {}, offline: true, savedAt: DateTime.now()),
          );
        },
        child: FutureBuilder<Payload>(
          future: _list,
          builder: (context, snap) {
            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Materi belum tersimpan di HP ini. Sambungkan internet sekali agar bisa dibaca tanpa sinyal.',
                    style: t.bodyLarge,
                  ),
                ],
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final items = ((snap.data!.body['materials'] as List?) ?? [])
                .cast<Map<String, dynamic>>();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Siapkan diri sebelum bencana. Materi dari pemda/BPBD dan tersimpan untuk dibaca tanpa sinyal.',
                  style: t.bodyLarge,
                ),
                const SizedBox(height: 8),
                if (items.isEmpty)
                  Text('Belum ada materi.', style: t.bodyLarge),
                for (final m in items)
                  Card(
                    child: ListTile(
                      minVerticalPadding: 14,
                      title: Text('${m['title']}', style: t.titleMedium),
                      subtitle: Text(
                        '${m['source']} · ${fmtDate(m['updated_at'])}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EducationDetailPage(
                            api: widget.api,
                            id: m['id'] as int,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class EducationDetailPage extends StatelessWidget {
  const EducationDetailPage({super.key, required this.api, required this.id});

  final GeosigaApi api;
  final int id;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Edukasi')),
      body: FutureBuilder<Payload>(
        future: api.load('education/$id'),
        builder: (context, snap) {
          if (snap.hasError) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Materi ini belum tersimpan di HP.',
                style: t.bodyLarge,
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final m = snap.data!.body;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              Text('${m['title']}', style: t.headlineMedium),
              const SizedBox(height: 6),
              Text(
                '${m['source']} · diperbarui ${fmtDate(m['updated_at'])}',
                style: t.bodySmall,
              ),
              const SizedBox(height: 16),
              Text(
                '${m['body']}',
                style: t.bodyLarge?.copyWith(color: Palette.ink),
              ),
              if (m['has_file'] == true) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: () =>
                      openLink(context, api.url('education/$id/file')),
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Buka lampiran (perlu internet)'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
