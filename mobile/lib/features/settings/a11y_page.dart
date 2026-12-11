import 'package:flutter/material.dart';

import '../../core/a11y.dart';
import '../../core/theme.dart';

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
                secondary: const Icon(
                  Icons.text_increase,
                  color: Palette.brandDark,
                ),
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
                secondary: const Icon(
                  Icons.volume_up,
                  color: Palette.brandDark,
                ),
                title: Text('Bacakan langkah otomatis', style: t.titleMedium),
                subtitle: const Text(
                  'Saat layar tindakan terbuka, langkah dan rute langsung dibacakan dengan suara.',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: Palette.brandWash,
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: Palette.brandDark),
              title: Text(
                'Selalu aktif: suara peringatan berbeda tiap tingkat, pola getar, layar berkedip pelan saat darurat '
                '(mati bila "kurangi animasi" di HP aktif), dan label untuk pembaca layar. '
                'Membantu pengguna tunanetra, lemah penglihatan, dan tuli.',
                style: t.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
