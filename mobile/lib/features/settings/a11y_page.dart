import 'package:flutter/material.dart';

import '../../core/a11y.dart';

class A11yPage extends StatelessWidget {
  const A11yPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Aksesibilitas')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ValueListenableBuilder(
            valueListenable: A11y.largeText,
            builder: (_, on, _) => Card(
              child: SwitchListTile(
                value: on,
                onChanged: (v) => A11y.set(large: v),
                title: Text('Teks besar', style: t.titleMedium),
                subtitle: const Text(
                  'Memperbesar semua teks di aplikasi, di atas ukuran dari pengaturan HP.',
                ),
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: A11y.autoRead,
            builder: (_, on, _) => Card(
              child: SwitchListTile(
                value: on,
                onChanged: (v) => A11y.set(read: v),
                title: Text('Bacakan langkah otomatis', style: t.titleMedium),
                subtitle: const Text(
                  'Saat layar tindakan terbuka, langkah dan rute langsung dibacakan dengan suara.',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Selalu aktif: suara peringatan berbeda tiap tingkat, pola getar, layar berkedip pelan saat darurat '
            '(mati bila "kurangi animasi" di HP aktif), dan label untuk pembaca layar.',
            style: t.bodyMedium,
          ),
        ],
      ),
    );
  }
}
