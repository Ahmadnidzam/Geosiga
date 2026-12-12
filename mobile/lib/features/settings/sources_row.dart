import 'package:flutter/material.dart';

import '../../core/open_link.dart';

/// Every source and technology that must be credited, in one place (UI-08).
/// Names only: PVMBG, Badan Geologi and ESDM logos are not allowed
/// (Technical Provisions 8.5). Full list: docs/komponen-dan-lisensi.md.
class SourcesRow extends StatelessWidget {
  const SourcesRow({super.key});

  static const _credits = [
    ('MAGMA Indonesia, PVMBG', 'https://magma.esdm.go.id'),
    ('BMKG', 'https://data.bmkg.go.id'),
    ('BNPB', 'https://bnpb.go.id'),
    (
      '© OpenStreetMap contributors (ODbL)',
      'https://www.openstreetmap.org/copyright',
    ),
    ('Global Volcanism Program', 'https://volcano.si.edu'),
    ('Wikidata', 'https://www.wikidata.org'),
    ('Flutter', 'https://flutter.dev'),
    ('flutter_map', 'https://pub.dev/packages/flutter_map'),
    ('Laravel', 'https://laravel.com'),
    ('llama.cpp', 'https://github.com/ggml-org/llama.cpp'),
    ('Qwen', 'https://huggingface.co/Qwen'),
    ('z.ai', 'https://z.ai'),
    ('Firebase', 'https://firebase.google.com'),
    ('Atkinson Hyperlegible', 'https://www.brailleinstitute.org/freefont'),
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(
        header: true,
        child: Text('Sumber:', style: Theme.of(context).textTheme.titleSmall),
      ),
      const SizedBox(height: 4),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            for (final (name, url) in _credits)
              ActionChip(
                label: Text(name),
                onPressed: () => openLink(context, url),
              ),
            ActionChip(
              avatar: const Icon(Icons.gavel, size: 18),
              label: const Text('Semua lisensi'),
              onPressed: () =>
                  showLicensePage(context: context, applicationName: 'GEOSIGA'),
            ),
          ],
        ),
      ),
    ],
  );
}
