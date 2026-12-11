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
import '../drill/drill_page.dart';
import '../privacy/privacy_page.dart';
import '../settings/a11y_page.dart';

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
        title: const Text('GEOSIGA'),
        actions: [
          IconButton(
            tooltip: 'Latihan (simulasi)',
            icon: const Icon(Icons.school_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const DrillPage())),
          ),
          IconButton(
            tooltip: 'Aksesibilitas',
            icon: const Icon(Icons.accessibility_new),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const A11yPage())),
          ),
          IconButton(
            tooltip: 'Privasi',
            icon: const Icon(Icons.shield_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PrivacyPage(
                  api: widget.api,
                  session: widget.session,
                  onWithdrawn: widget.onConsentChanged,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.session.choice == 'granted'
          ? _HelpBar(onPressed: _askHelp)
          : null,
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
            child: const Text('Kirim'),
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

class _HelpBar extends StatelessWidget {
  const _HelpBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Palette.danger,
          minimumSize: const Size.fromHeight(56),
        ),
        icon: const Icon(Icons.sos),
        label: const Text('Minta bantuan'),
      ),
    ),
  );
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
