import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/location.dart';
import '../../core/speech.dart';
import '../../core/theme.dart';
import 'settings_page.dart';

/// Top-right menu on the main tabs (UI-04): settings, read the page
/// aloud (UI-06) and the SOS help request.
class MainMenuButton extends StatelessWidget {
  const MainMenuButton({
    super.key,
    required this.api,
    required this.session,
    required this.onConsentChanged,
    required this.readText,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onConsentChanged;

  /// Main content of the current page, for "Bacakan halaman".
  final Future<String> Function() readText;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      icon: const Icon(Icons.menu, size: 30),
      onSelected: (v) async {
        switch (v) {
          case 'sos':
            await _askHelp(context);
          case 'read':
            await Speech.say(await readText());
          default:
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SettingsPage(
                  api: api,
                  session: session,
                  onConsentChanged: onConsentChanged,
                ),
              ),
            );
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'settings',
          child: ListTile(
            leading: Icon(Icons.settings_outlined),
            title: Text('Pengaturan'),
          ),
        ),
        const PopupMenuItem(
          value: 'read',
          child: ListTile(
            leading: Icon(Icons.record_voice_over_outlined),
            title: Text('Bacakan halaman'),
          ),
        ),
        const PopupMenuItem(
          value: 'sos',
          child: ListTile(
            leading: Icon(Icons.sos, color: Palette.danger, size: 30),
            title: Text('SOS · Minta bantuan'),
          ),
        ),
      ],
    );
  }

  /// Help button (MB-12): logs location for the local pemda; never a substitute for 112.
  Future<void> _askHelp(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Kirim permintaan bantuan?'),
        content: const Text(
          'Lokasi Anda dikirim ke pemda/BPBD setempat bila wilayah Anda terdampak. Bantuan tidak dijamin. Dalam keadaan darurat, telepon 112.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(backgroundColor: Palette.danger),
            child: const Text('Ya'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final pos = await currentPosition();
    if (pos == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Lokasi tidak didapat. Nyalakan GPS dan izinkan lokasi, atau telepon 112.',
          ),
        ),
      );
      return;
    }
    try {
      final res = await api.send(
        'POST',
        'devices/me/help',
        token: session.token,
        body: {'latitude': pos.latitude, 'longitude': pos.longitude},
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text('${res['message']}'),
          duration: const Duration(seconds: 8),
        ),
      );
    } on ApiError catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('${e.message} Telepon 112 bila darurat.')),
      );
    }
  }
}
