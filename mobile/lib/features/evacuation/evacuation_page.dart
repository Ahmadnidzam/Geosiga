import 'package:flutter/material.dart';

import '../../core/live_data.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../action/action_page.dart';
import '../alerts/alerts_page.dart';

/// Evakuasi tab (UI-07): only for people affected now. Shows the procedure
/// and route for the most serious nearby alert, otherwise says there is none.
class EvacuationPage extends StatelessWidget {
  const EvacuationPage({
    super.key,
    required this.live,
    required this.onAlert,
    required this.onDrill,
    this.menu,
  });

  final LiveData live;
  final ValueChanged<Map<String, dynamic>> onAlert;
  final VoidCallback onDrill;
  final Widget Function(Future<String> Function() readText)? menu;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: live,
    builder: (context, _) {
      final threat = live.threat;
      if (threat != null) {
        return ActionPage(
          key: ValueKey(threat['id']),
          alert: threat,
          notCurrent: live.notCurrent,
          title: 'Jalur Evakuasi',
          menu: menu,
        );
      }
      return _calm(context);
    },
  );

  Widget _calm(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (icon, color, title, text) = switch (live.nearby) {
      NearbyState.safe => (
        Icons.verified_user,
        Palette.level[1]!,
        'Tidak ada bencana di sekitar Anda',
        'Jalur evakuasi dan langkahnya muncul otomatis di sini bila ada peringatan untuk lokasi Anda.',
      ),
      NearbyState.notice => (
        Icons.info_outline,
        Palette.inkSoft,
        'Tidak ada peringatan evakuasi di sekitar Anda',
        'Ada pemberitahuan tingkat Perhatian. Baca langkah bersiapnya, pantau kanal resmi, dan ikuti arahan petugas.',
      ),
      NearbyState.notCurrent => (
        Icons.history,
        Palette.inkSoft,
        'Keadaan sekitar belum bisa dipastikan',
        'Data resmi terakhir sudah tidak terkini. Ikuti arahan petugas dan kanal resmi.',
      ),
      NearbyState.locating => (
        Icons.my_location,
        Palette.inkSoft,
        'Memeriksa sekitar Anda',
        'Mencocokkan lokasi Anda dengan peringatan resmi.',
      ),
      NearbyState.unavailable || NearbyState.threat => (
        Icons.location_off_outlined,
        Palette.inkSoft,
        'Keadaan sekitar belum diketahui',
        'Nyalakan GPS dan internet agar peringatan di sekitar Anda bisa diperiksa.',
      ),
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jalur Evakuasi'),
        actions: [?menu?.call(() async => '$title. $text')],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 96),
        children: [
          Appear(
            child: CircleAvatar(
              radius: 56,
              backgroundColor: color,
              child: Icon(icon, size: 60, color: Colors.white),
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            liveRegion: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: t.headlineMedium,
            ),
          ),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: t.bodyLarge),
          const SizedBox(height: 16),
          for (final a in live.mine)
            AlertTile(alert: a, nearby: true, onTap: () => onAlert(a)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onDrill,
            icon: const Icon(Icons.school_outlined),
            label: const Text('Coba simulasi evakuasi'),
          ),
          const SizedBox(height: 20),
          Text(
            'Diperbarui ${live.updated}${live.notCurrent ? ' · TIDAK TERKINI' : ''}\n'
            'Sumber: MAGMA Indonesia, PVMBG; BMKG. Gunung api dihitung di sekitar Anda bila berjarak paling jauh 30 km '
            '(aturan GEOSIGA, bukan zona resmi). GEOSIGA bukan kanal peringatan resmi.',
            textAlign: TextAlign.center,
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}
