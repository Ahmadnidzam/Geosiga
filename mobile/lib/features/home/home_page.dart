import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/alert_notifier.dart';
import '../../core/device_session.dart';
import '../../core/evac_package.dart';
import '../../core/format.dart';
import '../../core/geosiga_api.dart';
import '../../core/location.dart';
import '../../core/theme.dart';
import '../action/action_page.dart';
import '../../core/open_link.dart';
import '../assistant/assistant.dart';
import '../assistant/assistant_page.dart';
import '../education/education_page.dart';
import '../offline/package_page.dart';
import '../route/evac_map_page.dart';

/// Home (MB-02): official statuses and active alerts, each with source, time,
/// and the not-an-official-channel notice. Values are shown exactly as published.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.api,
    required this.session,
    required this.onConsentChanged,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onConsentChanged;

  /// Mountain picture under the status card; optional asset.
  static const heroAsset = 'assets/brand/home-hero.jpg';

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Payload? _status;
  Payload? _alerts;
  String? _error;
  Timer? _timer;
  bool _staleNoticeShown = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _alertsPath {
    final q = widget.session.alertsQuery;
    return q == null ? 'alerts' : 'alerts?$q';
  }

  /// In-app fallback (MB-04): notify fresh alerts that concern this device
  /// when push did not arrive. Stored copies never trigger notifications.
  Future<void> _notifyNew(Payload alerts) async {
    if (alerts.notCurrent) return;
    final mine = ((alerts.body['alerts'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((a) => a['for_you'] == true && a['tier'] != null)
        .toList();
    // Prepare before the network may go (MB-05): on a concerning alert, or daily.
    final saved = (await EvacPackage.load()).savedAt;
    if (mine.isNotEmpty ||
        saved == null ||
        DateTime.now().difference(saved) > const Duration(hours: 24)) {
      EvacPackage.refresh(widget.api, widget.session, mine);
    }
    for (final a
        in ((alerts.body['alerts'] as List?) ?? [])
            .cast<Map<String, dynamic>>()) {
      if (a['for_you'] == true) await AlertNotifier.instance.show(a);
    }
  }

  Future<void> _refresh() async {
    try {
      final results = await Future.wait([
        widget.api.load('status'),
        widget.api.load(_alertsPath),
      ]);
      if (!mounted) return;
      setState(() {
        _status = results[0];
        _alerts = results[1];
        _error = null;
      });
      _noticeStale(results[0].notCurrent || results[1].notCurrent);
      await _notifyNew(results[1]);
    } on Exception {
      if (!mounted) return;
      // Nothing stored yet and the server is unreachable: say so honestly.
      setState(
        () => _error =
            'Data tidak tersedia. Periksa koneksi lalu tarik ke bawah untuk mencoba lagi.',
      );
    }
  }

  /// Stale data is announced once per episode by snackbar; the footer keeps
  /// marking it as not current while it lasts (Technical Provisions 8.4).
  void _noticeStale(bool notCurrent) {
    if (!notCurrent) {
      _staleNoticeShown = false;
      return;
    }
    if (_staleNoticeShown) return;
    _staleNoticeShown = true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Data tidak terkini. Terakhir diperbarui ${_lastUpdate(_status!)}.',
        ),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final alerts = _alerts;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/brand/logo-geosiga.png',
                width: 34,
                height: 34,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 10),
            const Text('GeoSiga'),
          ],
        ),
        actions: [
          // Help (MB-12): only with consent; the dialog asks to confirm first.
          if (widget.session.choice == 'granted')
            IconButton(
              tooltip: 'Minta bantuan',
              icon: const Icon(Icons.sos, color: Palette.onBrand, size: 32),
              onPressed: _askHelp,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null) _Banner(_error!),
            if (status == null && _error == null)
              const Center(child: CircularProgressIndicator()),
            if (widget.session.regionName != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Wilayah pilihan: ${widget.session.regionName}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            if (status != null) ...[
              _StatusHero(
                volcano: _topVolcano(status),
                updated: _lastUpdate(status),
                notCurrent: status.notCurrent,
              ),
              const SizedBox(height: 12),
              _todoCard(alerts),
              const SizedBox(height: 12),
              _shortcuts(alerts),
              _Section('Peringatan aktif'),
              ..._alertCards(alerts),
              _Section('Tingkat aktivitas gunung api'),
              ..._volcanoTiles(status),
              const SizedBox(height: 16),
              _Footer(
                status,
                updated: _lastUpdate(status),
                notCurrent: status.notCurrent || (alerts?.notCurrent ?? false),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _alertCards(Payload? alerts) {
    final items = ((alerts?.body['alerts'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((a) => a['tier'] != null)
        .toList();
    if (items.isEmpty) return [const Text('Tidak ada peringatan aktif.')];
    return [
      for (final a in items.take(20))
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _tierColor(a['tier'] as int),
              foregroundColor: Palette.onLevel((a['tier'] as int) + 1),
              child: Text('${a['tier']}'),
            ),
            title: Text(
              a['for_you'] == true
                  ? 'UNTUK WILAYAH ANDA · ${a['title']}'
                  : a['title'] as String,
            ),
            subtitle: Text(
              [
                if (a['official_level'] != null)
                  'Status resmi: ${a['official_level']}',
                if (a['area'] != null) 'Wilayah: ${a['area']}',
                'Sumber: ${a['source']} · ${fmtTime(a['published_at'])}',
              ].join('\n'),
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => ActionPage(alert: a)),
            ),
          ),
        ),
    ];
  }

  List<Widget> _volcanoTiles(Payload status) {
    final all = ((status.body['volcanoes'] as List?) ?? [])
        .cast<Map<String, dynamic>>();
    final raised = all.where((v) => (v['level'] as int) >= 2).toList();
    return [
      for (final v in raised)
        ListTile(
          leading: CircleAvatar(
            backgroundColor: _levelColor(v['level'] as int),
            foregroundColor: Palette.onLevel(v['level'] as int),
            child: Text('${v['level']}'),
          ),
          title: Text(v['name'] as String),
          // Status text verbatim from MAGMA (Technical Provisions 8.2-8.3).
          subtitle: Text(
            '${v['status']} · berlaku sejak ${fmtDate(v['valid_from'])}',
          ),
        ),
      Text(
        '${all.length - raised.length} gunung api lain pada Level I (Normal).',
      ),
    ];
  }

  /// Highest official level, shown first; values stay exactly as published.
  Map<String, dynamic>? _topVolcano(Payload status) {
    final all = ((status.body['volcanoes'] as List?) ?? [])
        .cast<Map<String, dynamic>>();
    if (all.isEmpty) return null;
    return all.reduce(
      (a, b) => (b['level'] as int) > (a['level'] as int) ? b : a,
    );
  }

  /// The alert the user most likely needs: theirs first, else any active one.
  Map<String, dynamic>? _topAlert(Payload? alerts) {
    final items = ((alerts?.body['alerts'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((a) => a['tier'] != null)
        .toList();
    return items.where((a) => a['for_you'] == true).firstOrNull ??
        items.firstOrNull;
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Widget _todoCard(Payload? alerts) {
    final t = Theme.of(context).textTheme;
    final top = _topAlert(alerts);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Palette.brandWash,
                  foregroundColor: Palette.brandDark,
                  child: Icon(Icons.fact_check_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Apa yang harus saya lakukan?',
                        style: t.titleMedium,
                      ),
                      Text(
                        top == null
                            ? 'Tidak ada peringatan aktif. Siapkan diri sebelum terjadi.'
                            : 'Ikuti langkah untuk: ${top['title']}',
                        style: t.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: top == null
                  ? () => _showAnswer('Langkah bersiap', AskIntent.prepare)
                  : () => _open(ActionPage(alert: top)),
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                top == null ? 'Lihat Langkah Bersiap' : 'Lihat Checklist Aksi',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shortcuts(Payload? alerts) {
    final top = _topAlert(alerts);
    final tiles = [
      _Shortcut(
        Icons.place_outlined,
        'Peta Risiko',
        () => _open(const EvacMapPage()),
      ),
      _Shortcut(
        Icons.directions_run,
        'Jalur Evakuasi',
        () => _open(top == null ? const EvacMapPage() : ActionPage(alert: top)),
      ),
      _Shortcut(
        Icons.download_for_offline_outlined,
        'Paket Offline',
        () => _open(PackagePage(api: widget.api, session: widget.session)),
      ),
      _Shortcut(
        Icons.menu_book_outlined,
        'Edukasi',
        () => _open(EducationPage(api: widget.api)),
      ),
      _Shortcut(
        Icons.smart_toy_outlined,
        'Asisten AI',
        () => _open(AssistantPage(api: widget.api, session: widget.session)),
      ),
      _Shortcut(
        Icons.call_outlined,
        'Kontak Darurat',
        () => _showAnswer('Kontak darurat', AskIntent.contacts),
      ),
    ];
    Widget row(List<Widget> items) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, w) in items.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: w),
          ],
        ],
      ),
    );
    return Column(
      children: [
        row(tiles.sublist(0, 3)),
        const SizedBox(height: 10),
        row(tiles.sublist(3)),
      ],
    );
  }

  /// Preparation steps or contacts from the stored package (works offline).
  Future<void> _showAnswer(String title, AskIntent intent) async {
    final package = await EvacPackage.load();
    final alerts = _alerts;
    final mine = ((alerts?.body['alerts'] as List?) ?? [])
        .cast<Map<String, dynamic>>()
        .where((a) => a['for_you'] == true)
        .toList();
    final a = RuleAssistant(
      package,
      mine,
      alertsCurrent: alerts != null && !alerts.notCurrent,
      alertsSavedAt: alerts?.savedAt,
    ).answer(intent);
    if (!mounted) return;
    final t = Theme.of(context).textTheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: t.titleLarge),
              const SizedBox(height: 8),
              Text(a.text, style: t.bodyLarge),
              const SizedBox(height: 8),
              Text(a.source, style: t.bodySmall),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Palette.danger),
                onPressed: () => openLink(c, 'tel:112'),
                icon: const Icon(Icons.call),
                label: const Text('Telepon 112'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Help button (MB-12): logs location for the local pemda; never a substitute for 112.
  Future<void> _askHelp() async {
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
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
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
      final res = await widget.api.send(
        'POST',
        'devices/me/help',
        token: widget.session.token,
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

  String _lastUpdate(Payload p) {
    final feed =
        (p.meta['feeds'] as Map<String, dynamic>?)?['magma.volcano-status']
            as Map<String, dynamic>?;
    return fmtTime(feed?['fetched_at'] ?? p.savedAt.toIso8601String());
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Card(
    color: Palette.dangerWash,
    child: ListTile(
      leading: const Icon(Icons.warning_amber, color: Palette.danger),
      title: Text(text),
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _Footer extends StatelessWidget {
  const _Footer(
    this.payload, {
    required this.updated,
    required this.notCurrent,
  });

  final Payload payload;
  final String updated;
  final bool notCurrent;

  @override
  Widget build(BuildContext context) => Text(
    'Diperbarui $updated${notCurrent ? ' · TIDAK TERKINI' : ''}\n'
    '${payload.meta['source'] ?? 'Sumber: MAGMA Indonesia, PVMBG'}\n'
    '${payload.meta['disclaimer'] ?? 'GEOSIGA bukan kanal peringatan resmi PVMBG.'}',
    style: Theme.of(context).textTheme.bodySmall,
  );
}

Color _tierColor(int tier) => Palette.level[tier + 1]!;

// Conventional MAGMA level colours: I green, II yellow, III orange, IV red.
Color _levelColor(int level) => Palette.level[level.clamp(1, 4)]!;

/// Top status card (UI-02): the highest official volcano level, verbatim,
/// with its validity, update time and a not-current mark when stale (8.4).
class _StatusHero extends StatelessWidget {
  const _StatusHero({
    required this.volcano,
    required this.updated,
    required this.notCurrent,
  });

  final Map<String, dynamic>? volcano;
  final String updated;
  final bool notCurrent;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final v = volcano;
    final level = (v?['level'] as int?) ?? 1;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: _levelColor(level),
                  foregroundColor: Palette.onLevel(level),
                  child: const Icon(Icons.warning_rounded, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v == null
                              ? 'Status gunung api'
                              : 'Status Gunung ${v['name']}',
                          style: t.titleMedium,
                        ),
                        Text(
                          v == null ? 'Belum ada data' : '${v['status']}',
                          style: t.headlineMedium?.copyWith(
                            color: level >= 3
                                ? Palette.danger
                                : Palette.brandDark,
                          ),
                        ),
                        Text(
                          [
                            if (v?['valid_from'] != null)
                              'Berlaku sejak ${fmtDate(v!['valid_from'])}',
                            'Diperbarui $updated',
                            if (notCurrent) 'TIDAK TERKINI',
                          ].join(' · '),
                          style: t.bodySmall,
                        ),
                        Text(
                          'Sumber: MAGMA Indonesia, PVMBG · bukan kanal peringatan resmi',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Image.asset(
            HomePage.heroAsset,
            height: 150,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            // Until the art is added the card simply has no picture.
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: Palette.brand),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
        ),
      ),
    ),
  );
}
