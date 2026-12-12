import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/hazard_kind.dart';
import '../../core/live_data.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';

/// Waspada tab (UI-07): every active alert in Indonesia with a count per
/// category. Tapping a count filters the list.
class AlertsPage extends StatefulWidget {
  const AlertsPage({
    super.key,
    required this.live,
    required this.onAlert,
    this.menu,
  });

  final LiveData live;
  final ValueChanged<Map<String, dynamic>> onAlert;
  final Widget Function(Future<String> Function() readText)? menu;

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  HazardKind? _kind;

  LiveData get live => widget.live;

  int _count(HazardKind k) =>
      live.active.where((a) => a['kind'] == k.key).length;

  String _readText() => [
    'Ada ${live.active.length} peringatan aktif di Indonesia.',
    for (final k in HazardKind.values) '${k.label}: ${_count(k)}.',
    if (live.mine.isNotEmpty)
      'Di sekitar Anda: ${live.mine.take(3).map((a) => a['title']).join('. ')}.',
    'Diperbarui ${live.updated}.',
    if (live.notCurrent) 'Data tidak terkini.',
    'Sumber: MAGMA Indonesia, PVMBG, dan BMKG. GEOSIGA bukan kanal peringatan resmi.',
  ].join(' ');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Waspada'),
      actions: [?widget.menu?.call(() async => _readText())],
    ),
    body: ListenableBuilder(
      listenable: live,
      builder: (context, _) {
        if (live.alerts != null) return _list(context);
        return Center(
          child: live.failed
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Daftar peringatan tidak tersedia. Periksa koneksi.',
                  ),
                )
              : const CircularProgressIndicator(),
        );
      },
    ),
  );

  Widget _list(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final mine = {for (final a in live.mine) a['id']};
    final shown = live.active.where(
      (a) => _kind == null || a['kind'] == _kind!.key,
    );
    // Nearby first; the server already sorted by tier and time.
    final ordered = [
      ...shown.where((a) => mine.contains(a['id'])),
      ...shown.where((a) => !mine.contains(a['id'])),
    ];
    final head = [
      _Total(total: live.active.length, nearby: mine.length),
      const SizedBox(height: 10),
      _kpiRow(HazardKind.volcano, HazardKind.earthquake),
      const SizedBox(height: 10),
      _kpiRow(HazardKind.groundMovement, HazardKind.weather),
      const SizedBox(height: 10),
      Text(
        'Diperbarui ${live.updated}${live.notCurrent ? ' · TIDAK TERKINI' : ''}\n'
        'Sumber: MAGMA Indonesia, PVMBG; BMKG · bukan kanal peringatan resmi',
        style: t.bodySmall,
      ),
      const SizedBox(height: 12),
      Text(
        _kind == null
            ? 'Semua peringatan aktif'
            : 'Peringatan ${_kind!.label.toLowerCase()}',
        style: t.titleLarge,
      ),
      const SizedBox(height: 4),
      if (ordered.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text('Tidak ada peringatan aktif.', style: t.bodyLarge),
        ),
    ];
    return RefreshIndicator(
      onRefresh: live.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: head.length + ordered.length,
        itemBuilder: (context, i) {
          if (i < head.length) return head[i];
          final a = ordered[i - head.length];
          return AlertTile(
            alert: a,
            nearby: mine.contains(a['id']),
            onTap: () => widget.onAlert(a),
          );
        },
      ),
    );
  }

  Widget _kpiRow(HazardKind a, HazardKind b) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _kpi(a)),
        const SizedBox(width: 10),
        Expanded(child: _kpi(b)),
      ],
    ),
  );

  Widget _kpi(HazardKind k) => _Kpi(
    kind: k,
    count: _count(k),
    selected: _kind == k,
    onTap: () => setState(() => _kind = _kind == k ? null : k),
  );
}

/// One alert with its official level, source and time.
class AlertTile extends StatelessWidget {
  const AlertTile({
    super.key,
    required this.alert,
    required this.onTap,
    this.nearby = false,
  });

  final Map<String, dynamic> alert;
  final bool nearby;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final level = ((alert['tier'] as num?)?.toInt() ?? 1).clamp(1, 3) + 1;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: nearby ? Palette.dangerWash : null,
      child: ListTile(
        minVerticalPadding: 12,
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Palette.level[level],
          foregroundColor: Palette.onLevel(level),
          child: Icon(HazardKind.of(alert['kind']).icon),
        ),
        title: Text(
          '${alert['title']}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(
          [
            if (nearby) 'Di sekitar Anda',
            if (alert['official_level'] != null)
              'Status resmi: ${alert['official_level']}',
            'Sumber: ${alert['source'] == 'BMKG' ? 'BMKG' : 'MAGMA Indonesia, PVMBG'} · ${fmtTime(alert['published_at'])}',
          ].join('\n'),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.total, required this.nearby});

  final int total, nearby;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget half(int n, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CountUp(
            n,
            style: t.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(label, style: t.bodyMedium?.copyWith(color: Colors.white)),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.ink,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          half(total, 'peringatan aktif di Indonesia'),
          const SizedBox(width: 16),
          half(nearby, 'di sekitar Anda'),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.kind,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final HazardKind kind;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? Palette.brandWash : Palette.sheet,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? Palette.brand : Palette.rule,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(kind.icon, size: 30, color: Palette.brand),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CountUp(count, style: t.headlineMedium),
                      Text(kind.label, style: t.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
