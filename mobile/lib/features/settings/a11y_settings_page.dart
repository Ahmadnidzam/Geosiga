import 'package:flutter/material.dart';

import '../../core/a11y.dart';
import '../../core/speech.dart';
import '../../core/theme.dart';

/// Pengaturan → Aksesibilitas (MB-07, UI-05, UI-06): every option on one page.
class A11ySettingsPage extends StatelessWidget {
  const A11ySettingsPage({super.key});

  static final _groups = [
    (
      'Tampilan',
      [
        (
          A11y.largeText,
          Icons.text_increase,
          'Teks besar',
          'Memperbesar semua tulisan di aplikasi.',
        ),
        (
          A11y.boldText,
          Icons.format_bold,
          'Teks tebal',
          'Menebalkan tulisan agar lebih mudah dibaca.',
        ),
        (
          A11y.highContrast,
          Icons.contrast,
          'Kontras tinggi',
          'Tulisan dan garis hitam di atas latar putih.',
        ),
        (
          A11y.reduceMotion,
          Icons.motion_photos_off_outlined,
          'Kurangi animasi',
          'Halaman berganti tanpa gerakan.',
        ),
      ],
    ),
    (
      'Tombol dan getar',
      [
        (
          A11y.bigTargets,
          Icons.touch_app_outlined,
          'Tombol lebih besar',
          'Memperluas area tekan tombol dan daftar.',
        ),
        (
          A11y.haptics,
          Icons.vibration,
          'Getar saat menekan',
          'HP bergetar singkat setiap kali layar diketuk.',
        ),
      ],
    ),
    (
      'Suara',
      [
        (
          A11y.autoRead,
          Icons.volume_up,
          'Bacakan langkah otomatis',
          'Langkah tindakan dibacakan tanpa menekan tombol.',
        ),
        (
          A11y.readAssistant,
          Icons.record_voice_over_outlined,
          'Bacakan jawaban asisten',
          'Jawaban asisten dibacakan begitu muncul.',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Aksesibilitas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (group, options) in _groups) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Semantics(
                header: true,
                child: Text(group, style: t.titleLarge),
              ),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (flag, icon, label, detail) in options)
                    ValueListenableBuilder(
                      valueListenable: flag,
                      builder: (_, on, _) => SwitchListTile(
                        value: on,
                        onChanged: (v) => A11y.setFlag(flag, v),
                        secondary: Icon(icon, color: Palette.brandDark),
                        title: Text(label, style: t.titleMedium),
                        subtitle: Text(detail, style: t.bodySmall),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const _SpeechRate(),
        ],
      ),
    );
  }
}

class _SpeechRate extends StatelessWidget {
  const _SpeechRate();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Kecepatan suara', style: t.titleMedium),
            Text(
              'Berlaku untuk semua yang dibacakan. Contoh suara diputar saat dipilih.',
              style: t.bodySmall,
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder(
              valueListenable: A11y.speechRate,
              builder: (_, rate, _) => SegmentedButton<double>(
                segments: const [
                  ButtonSegment(value: A11y.slowRate, label: Text('Lambat')),
                  ButtonSegment(value: A11y.normalRate, label: Text('Normal')),
                  ButtonSegment(value: A11y.fastRate, label: Text('Cepat')),
                ],
                selected: {rate},
                onSelectionChanged: (v) {
                  A11y.setRate(v.first);
                  Speech.say('Contoh kecepatan suara.');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
