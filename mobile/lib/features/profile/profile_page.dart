import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/theme.dart';
import '../drill/drill_page.dart';
import '../privacy/policy_page.dart';
import '../privacy/privacy_page.dart';
import '../settings/a11y_page.dart';

/// Profil tab (UI-02): settings that used to sit in the home app bar.
/// There are no accounts; this only shows what is stored on this phone.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.api,
    required this.session,
    required this.onConsentChanged,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onConsentChanged;

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/brand/logo-geosiga.png',
                  width: 48,
                  height: 48,
                  excludeFromSemantics: true,
                ),
              ),
              title: Text(
                session.regionName ?? 'Wilayah dari lokasi HP',
                style: t.titleMedium,
              ),
              subtitle: Text(
                session.choice == 'granted'
                    ? 'Peringatan memakai lokasi yang Anda setujui.'
                    : 'Peringatan memakai wilayah yang Anda pilih.',
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                _Tile(
                  icon: Icons.accessibility_new,
                  title: 'Aksesibilitas',
                  subtitle: 'Suara, teks besar',
                  onTap: () => _open(context, const A11yPage()),
                ),
                _Tile(
                  icon: Icons.shield_outlined,
                  title: 'Privasi',
                  subtitle: 'Persetujuan data dan pencabutan',
                  onTap: () => _open(
                    context,
                    PrivacyPage(
                      api: api,
                      session: session,
                      onWithdrawn: onConsentChanged,
                    ),
                  ),
                ),
                _Tile(
                  icon: Icons.school_outlined,
                  title: 'Latihan (simulasi)',
                  subtitle: 'Berlatih tanpa peringatan sungguhan',
                  onTap: () => _open(context, const DrillPage()),
                ),
                _Tile(
                  icon: Icons.description_outlined,
                  title: 'Kebijakan privasi',
                  onTap: () => _open(context, const PolicyPage()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Data bencana bersumber dari MAGMA Indonesia (PVMBG) dan BMKG. '
            'GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG; ikuti arahan petugas.',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: CircleAvatar(
      backgroundColor: Palette.brandWash,
      foregroundColor: Palette.brandDark,
      child: Icon(icon),
    ),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
