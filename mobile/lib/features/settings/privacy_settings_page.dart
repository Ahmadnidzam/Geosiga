import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/theme.dart';
import '../consent/phone_page.dart';
import '../privacy/policy_page.dart';
import 'server_action.dart';

/// Pengaturan → Privasi (MB-16, UI-06): sharing, phone number and the policy,
/// all usable in place.
class PrivacySettingsPage extends StatefulWidget {
  const PrivacySettingsPage({
    super.key,
    required this.api,
    required this.session,
  });

  final GeosigaApi api;
  final DeviceSession session;

  @override
  State<PrivacySettingsPage> createState() => _PrivacySettingsPageState();
}

class _PrivacySettingsPageState extends State<PrivacySettingsPage>
    with ServerAction {
  DeviceSession get s => widget.session;

  /// Pemda sharing is optional (MB-16): turning it on asks for a name;
  /// turning it off deletes name and phone on the server (Pasal 9).
  Future<void> _setPemda(bool on) async {
    String? name;
    if (on) {
      name = await _askName();
      if (name == null) return;
    } else if (!await confirm(
      'Berhenti berbagi ke pemda?',
      'Nama dan nomor HP dihapus dari server.',
      'Berhenti',
    )) {
      return;
    }
    await run(() async {
      await widget.api.send(
        'PATCH',
        'devices/me',
        token: s.token,
        body: {'consent_pemda': on, 'name': ?name},
      );
      await s.update(consentPemda: on, phoneVerified: on ? null : false);
    });
  }

  Future<String?> _askName() {
    // Not disposed: the dialog's closing animation still reads it.
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Nama'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 100,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) Navigator.pop(d, c.text.trim());
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Privasi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              value: s.consentPemda,
              onChanged: busy ? null : _setPemda,
              secondary: const Icon(
                Icons.groups_outlined,
                color: Palette.brandDark,
              ),
              title: Text(
                'Bagikan nama dan nomor HP ke pemda/BPBD',
                style: t.titleMedium,
              ),
              subtitle: Text(
                'Hanya terlihat oleh pemda setempat saat wilayah Anda terdampak.',
                style: t.bodySmall,
              ),
            ),
          ),
          if (error != null) errorText(),
          if (s.consentPemda)
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                // Verifying rebuilds the tile closed, with an empty form.
                key: ValueKey(s.phoneVerified),
                initiallyExpanded: !s.phoneVerified,
                maintainState: true,
                leading: const Icon(
                  Icons.phone_outlined,
                  color: Palette.brandDark,
                ),
                title: Text('Nomor HP', style: t.titleMedium),
                subtitle: Text(
                  s.phoneVerified
                      ? 'Sudah terverifikasi. Ketuk untuk mengubah.'
                      : 'Belum ada nomor terverifikasi.',
                  style: t.bodySmall,
                ),
                childrenPadding: const EdgeInsets.all(16),
                children: [
                  PhoneForm(
                    api: widget.api,
                    session: s,
                    onVerified: () => setState(() {}),
                  ),
                ],
              ),
            ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              leading: const Icon(
                Icons.description_outlined,
                color: Palette.brandDark,
              ),
              title: Text('Kebijakan privasi', style: t.titleMedium),
              subtitle: Text(
                'Data yang dipakai dan hak Anda. Ketuk untuk membaca.',
                style: t.bodySmall,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: const [PolicyText()],
            ),
          ),
        ],
      ),
    );
  }
}
