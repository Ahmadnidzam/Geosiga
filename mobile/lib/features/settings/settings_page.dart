import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/theme.dart';
import 'a11y_settings_page.dart';
import 'offline_ai_page.dart';
import 'privacy_settings_page.dart';
import 'server_action.dart';
import 'sources_row.dart';

/// Pengaturan (UI-04, UI-06): one row per section, each opening a page where
/// every control is usable directly; leaving sits at the bottom.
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

class _SettingsPageState extends State<SettingsPage> with ServerAction {
  DeviceSession get s => widget.session;

  /// No accounts: leaving withdraws consent and deletes this device's
  /// server data (UU PDP Pasal 9, 40), then asks for consent again (MB-16).
  Future<void> _logout() => run(() async {
    if (!await confirm(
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

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Row(
            icon: Icons.accessibility_new,
            title: 'Aksesibilitas',
            detail: 'Tampilan, tombol dan getar, suara',
            onTap: () => _open(const A11ySettingsPage()),
          ),
          _Row(
            icon: Icons.lock_outline,
            title: 'Privasi',
            detail: 'Berbagi ke pemda/BPBD, nomor HP, kebijakan privasi',
            onTap: () =>
                _open(PrivacySettingsPage(api: widget.api, session: s)),
          ),
          _Row(
            icon: Icons.memory,
            title: 'AI offline',
            detail: 'Unduhan dan status AI tanpa internet',
            onTap: () => _open(const OfflineAiPage()),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null) errorText(),
            _Row(
              icon: Icons.logout,
              title: 'Keluar',
              detail: 'Hapus data HP ini dari server',
              danger: true,
              onTap: busy ? null : _logout,
            ),
            const SizedBox(height: 8),
            const SourcesRow(),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final color = danger ? Palette.danger : Palette.brandDark;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: danger ? Palette.dangerWash : Palette.brandWash,
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: t.titleMedium?.copyWith(color: danger ? color : null),
        ),
        subtitle: Text(detail, style: t.bodySmall),
        trailing: danger ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
