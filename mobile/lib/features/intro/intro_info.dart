import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/alert_notifier.dart';
import '../../core/location.dart';
import '../../core/theme.dart';

/// First-open briefing inside the intro (UI-02): what GEOSIGA is and is not,
/// and every phone permission it uses, each explained before the system
/// asks. Nothing here is required to continue.
class IntroInfo extends StatefulWidget {
  const IntroInfo({
    super.key,
    required this.locationConsented,
    required this.onContinue,
  });

  /// Location permission is only asked when the user agreed to share it.
  final bool locationConsented;
  final VoidCallback onContinue;

  @override
  State<IntroInfo> createState() => _IntroInfoState();
}

class _IntroInfoState extends State<IntroInfo> {
  final _asked = <String>{};

  Future<void> _ask(String key, Future<void> Function() request) async {
    try {
      await request();
    } on Exception {
      // Refused or unavailable: the feature explains itself when used.
    }
    if (mounted) setState(() => _asked.add(key));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text('Sebelum mulai', style: t.titleLarge),
        ),
        const SizedBox(height: 8),
        const _Fact(
          Icons.campaign_outlined,
          'Status gunung api ditampilkan persis dari MAGMA Indonesia (PVMBG). '
          'GEOSIGA bukan kanal peringatan resmi; selalu ikuti arahan petugas.',
        ),
        const _Fact(
          Icons.download_done,
          'Panduan, peta, dan rute evakuasi tersimpan otomatis di HP saat ada peringatan, '
          'agar tetap bisa dibuka tanpa sinyal.',
        ),
        const _Fact(Icons.call, 'Dalam keadaan darurat, telepon 112.'),
        const SizedBox(height: 8),
        Text('Izin yang dipakai', style: t.titleMedium),
        _Permission(
          icon: Icons.notifications_active_outlined,
          title: 'Notifikasi peringatan',
          why:
              'Agar peringatan berbunyi, bergetar, dan tampil layar penuh saat darurat.',
          asked: _asked.contains('notif'),
          onAsk: () => _ask('notif', AlertNotifier.instance.requestPermissions),
        ),
        if (widget.locationConsented)
          _Permission(
            icon: Icons.my_location,
            title: 'Lokasi',
            why: 'Untuk menentukan peringatan wilayah Anda dan rute evakuasi.',
            asked: _asked.contains('loc'),
            onAsk: () => _ask('loc', currentPosition),
          ),
        _Permission(
          icon: Icons.mic_none,
          title: 'Mikrofon (opsional)',
          why:
              'Untuk bertanya ke asisten dengan suara. GEOSIGA tidak menerima rekaman.',
          asked: _asked.contains('mic'),
          onAsk: () => _ask('mic', SpeechToText().initialize),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: widget.onContinue, child: const Text('Lanjut')),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Palette.brandDark),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}

class _Permission extends StatelessWidget {
  const _Permission({
    required this.icon,
    required this.title,
    required this.why,
    required this.asked,
    required this.onAsk,
  });

  final IconData icon;
  final String title;
  final String why;
  final bool asked;
  final VoidCallback onAsk;

  // A Row, not a ListTile: the intro measures intrinsic height, which
  // ListTile reports too small (panel overflowed on small screens).
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: Palette.brandDark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.bodyLarge),
                Text(why, style: t.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          asked
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(
                    Icons.check_circle,
                    color: Palette.brand,
                    semanticLabel: 'sudah diminta',
                  ),
                )
              : OutlinedButton(onPressed: onAsk, child: const Text('Izinkan')),
        ],
      ),
    );
  }
}
