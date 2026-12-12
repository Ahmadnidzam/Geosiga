import 'package:flutter/material.dart';

import '../../core/a11y.dart';
import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/speech.dart';
import '../../core/theme.dart';
import '../consent/phone_page.dart';
import '../privacy/policy_page.dart';

/// Pengaturan (UI-04): one page for accessibility and privacy (MB-07, MB-12),
/// replacing the Profil tab. Explanations live in the privacy policy; this
/// page only shows status and controls.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.api,
    required this.session,
    required this.onConsentChanged,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onConsentChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static final _flags = [
    (A11y.largeText, Icons.text_increase, 'Teks besar'),
    (A11y.boldText, Icons.format_bold, 'Teks tebal'),
    (A11y.highContrast, Icons.contrast, 'Kontras tinggi'),
    (A11y.bigTargets, Icons.touch_app_outlined, 'Tombol lebih besar'),
    (A11y.reduceMotion, Icons.motion_photos_off_outlined, 'Kurangi animasi'),
    (A11y.haptics, Icons.vibration, 'Getar saat menekan'),
    (A11y.autoRead, Icons.volume_up, 'Bacakan langkah otomatis'),
    (
      A11y.readAssistant,
      Icons.record_voice_over_outlined,
      'Bacakan jawaban asisten',
    ),
  ];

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

  /// Pemda sharing is optional (MB-16): turning it on asks for a name;
  /// turning it off deletes name and phone on the server (Pasal 9).
  Future<void> _setPemda(bool on) async {
    String? name;
    if (on) {
      name = await _askName();
      if (name == null) return;
    } else if (!await _confirm(
      'Berhenti berbagi ke pemda?',
      'Nama dan nomor HP dihapus dari server.',
      'Berhenti',
    )) {
      return;
    }
    await _run(() async {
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

  /// No accounts: leaving withdraws consent and deletes this device's
  /// server data (UU PDP Pasal 9, 40), then asks for consent again (MB-16).
  Future<void> _logout() => _run(() async {
    if (!await _confirm(
      'Keluar?',
      'Data HP ini di server dihapus dan peringatan berhenti.',
      'Keluar',
    )) {
      return;
    }
    await widget.api.send('DELETE', 'devices/me', token: s.token);
    await s.clear();
    widget.onConsentChanged();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Header('Aksesibilitas'),
          Card(
            child: Column(
              children: [
                for (final (flag, icon, label) in _flags)
                  ValueListenableBuilder(
                    valueListenable: flag,
                    builder: (_, on, _) => SwitchListTile(
                      value: on,
                      onChanged: (v) => A11y.setFlag(flag, v),
                      secondary: Icon(icon, color: Palette.brandDark),
                      title: Text(label, style: t.titleMedium),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text('Kecepatan suara', style: t.titleMedium),
          const SizedBox(height: 8),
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
          const _Header('Privasi'),
          Card(
            child: SwitchListTile(
              value: s.consentPemda,
              onChanged: _busy ? null : _setPemda,
              title: Text(
                'Bagikan nama dan nomor HP ke pemda/BPBD',
                style: t.titleMedium,
              ),
            ),
          ),
          if (s.consentPemda)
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
                    ? 'Ubah nomor HP'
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
          Card(
            child: ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Kebijakan privasi'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PolicyPage()),
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _logout,
            style: OutlinedButton.styleFrom(
              foregroundColor: Palette.danger,
              side: const BorderSide(color: Palette.danger),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}
