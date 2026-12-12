import 'package:flutter/material.dart';

import '../../core/device_session.dart';
import '../../core/evac_package.dart';
import '../../core/format.dart';
import '../../core/geosiga_api.dart';
import '../../core/hazard_map.dart';
import '../../core/speech.dart';
import '../../core/theme.dart';
import '../assistant/offline_model_card.dart';

/// Offline tab (UI-02): what the evacuation package (MB-05) holds on this
/// phone, when it was saved, a manual refresh, and the offline AI download.
class PackagePage extends StatefulWidget {
  const PackagePage({
    super.key,
    required this.api,
    required this.session,
    this.menu,
  });

  final GeosigaApi api;
  final DeviceSession session;

  /// Top-right menu from the shell (UI-04); none when opened from home.
  final Widget? menu;

  @override
  State<PackagePage> createState() => _PackagePageState();
}

class _PackagePageState extends State<PackagePage> {
  EvacPackage? _package;
  Map<String, dynamic>? _zones;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final package = await EvacPackage.load();
    final zones = await HazardMapStore.meta();
    if (mounted) {
      setState(() {
        _package = package;
        _zones = zones;
      });
    }
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    final before = _package?.savedAt;
    await EvacPackage.refresh(widget.api, widget.session, const []);
    await _load();
    if (!mounted) return;
    setState(() => _refreshing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _package?.savedAt != before
              ? 'Paket diperbarui.'
              : 'Paket tidak bisa diperbarui sekarang; paket lama tetap tersimpan.',
        ),
      ),
    );
  }

  String _readText() {
    final p = _package;
    if (p == null) return 'Paket sedang dimuat.';
    final saved = p.savedAt;
    return [
      saved == null
          ? 'Paket belum tersimpan. Sambungkan internet lalu perbarui paket.'
          : 'Paket siaga tersimpan ${fmtTime(saved.toIso8601String())}.',
      if (p.region?['name'] != null) 'Wilayah paket: ${p.region!['name']}.',
      _zones == null
          ? 'Peta zona bahaya belum tersimpan.'
          : 'Peta zona bahaya PVMBG tersimpan.',
      '${p.templates.length} templat arahan dan ${p.localGuides.length} panduan pemda.',
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = _package;
    final saved = p?.savedAt != null;
    final points = p?.assemblyPoints.length ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paket Offline'),
        actions: [
          ReadPageButton(text: () async => _readText()),
          ?widget.menu,
        ],
      ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SizedBox(height: 8),
                Center(
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: saved ? Palette.brand : Palette.rule,
                    child: Icon(
                      saved ? Icons.check_rounded : Icons.cloud_off,
                      size: 56,
                      color: saved ? Palette.onBrand : Palette.inkSoft,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text(
                    saved ? 'Paket Siaga Tersimpan' : 'Paket Belum Tersimpan',
                    textAlign: TextAlign.center,
                    style: t.headlineMedium,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  saved
                      ? 'Disimpan ${fmtTime(p.savedAt!.toIso8601String())}. Informasi penting tetap bisa dibuka tanpa internet.'
                      : 'Sambungkan internet lalu perbarui agar panduan dan peta tersedia saat sinyal hilang.',
                  textAlign: TextAlign.center,
                  style: t.bodyMedium,
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      _Item(
                        ok: true,
                        icon: Icons.map_outlined,
                        title: 'Peta jalan Magelang',
                        note: 'Bawaan aplikasi, © kontributor OpenStreetMap',
                      ),
                      _Item(
                        ok: _zones != null,
                        icon: Icons.layers_outlined,
                        title: 'Peta zona bahaya PVMBG',
                        note: _zones == null
                            ? 'Belum tersimpan'
                            : 'Ditampilkan apa adanya dari PVMBG',
                      ),
                      _Item(
                        ok: saved,
                        icon: Icons.directions_walk,
                        title: 'Rute evakuasi',
                        note: points > 0
                            ? 'Dihitung di HP; $points titik kumpul pemda'
                            : 'Dihitung di HP ke titik aman terdekat',
                      ),
                      _Item(
                        ok: p.templates.isNotEmpty,
                        icon: Icons.menu_book_outlined,
                        title: 'Panduan keselamatan',
                        note:
                            '${p.templates.length} templat arahan, ${p.localGuides.length} panduan pemda',
                      ),
                      const _Item(
                        ok: true,
                        icon: Icons.call_outlined,
                        title: 'Kontak darurat',
                        note: '112, ditambah kontak di panduan pemda',
                      ),
                    ],
                  ),
                ),
                if (p.region?['name'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Wilayah paket: ${p.region!['name']}',
                      textAlign: TextAlign.center,
                      style: t.bodyMedium,
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _refreshing ? null : _refresh,
                  icon: _refreshing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Icon(Icons.download),
                  label: Text(
                    _refreshing ? 'Memperbarui...' : 'Perbarui paket',
                  ),
                ),
                const SizedBox(height: 16),
                const OfflineModelCard(),
                const SizedBox(height: 8),
                Text(
                  'Paket juga diperbarui otomatis saat ada peringatan untuk wilayah Anda dan tiap 24 jam.',
                  style: t.bodySmall,
                ),
              ],
            ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.ok,
    required this.icon,
    required this.title,
    required this.note,
  });

  final bool ok;
  final IconData icon;
  final String title;
  final String note;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: Palette.brandDark),
    title: Text(title),
    subtitle: Text(note),
    trailing: Icon(
      ok ? Icons.check_circle : Icons.radio_button_unchecked,
      color: ok ? Palette.brand : Palette.inkSoft,
      semanticLabel: ok ? 'tersimpan' : 'belum tersimpan',
    ),
  );
}
