import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/geosiga_api.dart';
import '../../core/open_link.dart';
import '../../core/speech.dart';
import '../../core/theme.dart';

/// Official MAGMA releases (MB-10): title as published, time, link to the
/// original, source and disclaimer. Cached copies are labelled as such.
class NewsPage extends StatefulWidget {
  const NewsPage({super.key, required this.api, this.menu});

  final GeosigaApi api;

  /// Top-right menu from the shell (UI-04); none when opened from home.
  final Widget Function(Future<String> Function() readText)? menu;

  static String kindLabel(Object? kind) => _kinds[kind] ?? '$kind';

  static const _kinds = {
    'laporan_khusus': 'Siaran pers',
    'pemberitahuan_letusan': 'Pemberitahuan letusan (VONA)',
    'laporan_aktivitas': 'Laporan aktivitas gunung api',
    'tanggapan_gerakan_tanah': 'Tanggapan gerakan tanah',
    'kajian_gempa': 'Kajian gempa bumi',
  };

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  late Future<Payload> _news = widget.api.load('news');

  Future<void> _refresh() async {
    final next = widget.api.load('news');
    setState(() => _news = next);
    await next.catchError(
      (Object _) => Payload(const {}, offline: true, savedAt: DateTime.now()),
    );
  }

  /// Latest titles with time, source and disclaimer, for "Bacakan halaman".
  Future<String> _readText() async {
    try {
      final p = await _news;
      final items = ((p.body['news'] as List?) ?? [])
          .cast<Map<String, dynamic>>()
          .take(5);
      return [
        if (p.notCurrent) 'Bukan daftar terkini.',
        if (items.isEmpty) 'Belum ada berita.',
        for (final n in items)
          '${n['title']}. Terbit ${fmtTime(n['published_at'])}.',
        'Sumber: MAGMA Indonesia, PVMBG. GEOSIGA bukan kanal peringatan resmi.',
      ].join(' ');
    } on Exception {
      return 'Berita tidak tersedia.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Berita resmi'),
        actions: [
          widget.menu?.call(_readText) ?? ReadPageButton(text: _readText),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<Payload>(
          future: _news,
          builder: (context, snap) {
            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Berita tidak tersedia. Periksa koneksi lalu tarik ke bawah untuk mencoba lagi.',
                    style: t.bodyLarge,
                  ),
                ],
              );
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final p = snap.data!;
            final items = ((p.body['news'] as List?) ?? [])
                .cast<Map<String, dynamic>>();
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (p.notCurrent)
                  Card(
                    color: Palette.dangerWash,
                    child: ListTile(
                      leading: const Icon(Icons.history, color: Palette.danger),
                      title: Text(
                        'Bukan daftar terkini. Tersimpan ${fmtTime(p.savedAt.toIso8601String())}.',
                      ),
                    ),
                  ),
                if (items.isEmpty)
                  Text('Belum ada berita.', style: t.bodyLarge),
                for (final n in items)
                  Card(
                    child: InkWell(
                      onTap: n['url'] == null
                          ? null
                          : () => openLink(context, '${n['url']}'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              NewsPage.kindLabel(n['kind']).toUpperCase(),
                              style: t.bodySmall?.copyWith(
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('${n['title']}', style: t.titleMedium),
                            if (n['ai_summary'] != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Ringkasan AI (bisa keliru, baca sumber asli): ${n['ai_summary']}',
                                style: t.bodyMedium,
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              'MAGMA Indonesia, PVMBG · terbit ${fmtTime(n['published_at'])}',
                              style: t.bodySmall,
                            ),
                            if (n['url'] != null)
                              Text(
                                'Buka sumber asli',
                                style: t.bodyMedium?.copyWith(
                                  color: Palette.accent,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  '${p.meta['source'] ?? 'Sumber: MAGMA Indonesia, PVMBG'}\n${p.meta['disclaimer'] ?? 'GEOSIGA bukan kanal peringatan resmi PVMBG.'}',
                  style: t.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
