import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/theme.dart';
import '../consent/phone_page.dart';
import 'policy_page.dart';

/// Privacy settings (MB-12): view status, verify phone, withdraw consent (Pasal 9).
class PrivacyPage extends StatefulWidget {
  const PrivacyPage({
    super.key,
    required this.api,
    required this.session,
    required this.onWithdrawn,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onWithdrawn;

  @override
  State<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends State<PrivacyPage> {
  bool _busy = false;
  String? _error;

  DeviceSession get s => widget.session;

  Future<bool> _confirm(String title, String body, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              style: TextButton.styleFrom(foregroundColor: Palette.danger),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiError catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setPemda(bool on) => _run(() async {
    if (!on &&
        !await _confirm(
          'Cabut berbagi ke pemda?',
          'Nama dan nomor HP Anda dihapus dari server. Peringatan tetap berjalan.',
          'Cabut',
        )) {
      return;
    }
    await widget.api.send(
      'PATCH',
      'devices/me',
      token: s.token,
      body: {'consent_pemda': on},
    );
    await s.update(consentPemda: on, phoneVerified: on ? null : false);
  });

  Future<void> _withdrawAll() => _run(() async {
    if (!await _confirm(
      'Cabut semua persetujuan?',
      'Semua data HP ini di server (lokasi, token notifikasi, nama, nomor HP, permintaan bantuan) dihapus dan HP ini berhenti menerima notifikasi.',
      'Cabut dan hapus',
    )) {
      return;
    }
    await widget.api.send('DELETE', 'devices/me', token: s.token);
    await s.clear();
    widget.onWithdrawn();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final granted = s.choice == 'granted';
    return Scaffold(
      appBar: AppBar(title: const Text('Privasi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              minVerticalPadding: 14,
              title: Text('Peringatan di sekitar saya', style: t.titleMedium),
              subtitle: Text(
                granted
                    ? 'Disetujui. Lokasi dan token notifikasi diproses untuk peringatan.'
                    : 'Tidak disetujui. Wilayah dipilih manual: ${s.regionName ?? '-'}.',
              ),
            ),
          ),
          if (granted)
            Card(
              child: SwitchListTile(
                value: s.consentPemda,
                onChanged: _busy ? null : _setPemda,
                title: Text(
                  'Bagikan nama dan nomor HP ke pemda/BPBD setempat',
                  style: t.titleMedium,
                ),
                subtitle: Text(
                  s.consentPemda
                      ? (s.phoneVerified
                            ? 'Aktif, nomor terverifikasi.'
                            : 'Aktif, nomor belum diverifikasi.')
                      : 'Tidak aktif.',
                ),
              ),
            ),
          if (granted && s.consentPemda)
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PhonePage(api: widget.api, session: s),
                        ),
                      );
                      setState(() {});
                    },
              child: Text(
                s.phoneVerified
                    ? 'Ubah nama atau nomor HP'
                    : 'Isi dan verifikasi nomor HP',
              ),
            ),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: t.bodyLarge?.copyWith(
                    color: Palette.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const PolicyPage())),
            child: const Text('Baca kebijakan privasi'),
          ),
          const Divider(height: 40),
          if (granted)
            OutlinedButton(
              onPressed: _busy ? null : _withdrawAll,
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.danger,
                side: const BorderSide(color: Palette.danger),
              ),
              child: const Text('Cabut semua persetujuan dan hapus data'),
            )
          else
            OutlinedButton(
              onPressed: () async {
                await s.clear();
                widget.onWithdrawn();
                if (context.mounted) {
                  Navigator.of(context).popUntil((r) => r.isFirst);
                }
              },
              child: const Text('Tinjau ulang pilihan persetujuan'),
            ),
        ],
      ),
    );
  }
}
