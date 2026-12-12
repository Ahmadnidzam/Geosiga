import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/live_data.dart';
import '../../core/motion.dart';
import '../../core/speech.dart';
import '../../core/theme.dart';

const _numerals = {1: 'I', 2: 'II', 3: 'III', 4: 'IV'};

/// Activity level of every Indonesian volcano, exactly as MAGMA publishes it
/// (Technical Provisions 8.2-8.3), with a count per level and a search.
class VolcanoPage extends StatefulWidget {
  const VolcanoPage({super.key, required this.live});

  final LiveData live;

  @override
  State<VolcanoPage> createState() => _VolcanoPageState();
}

class _VolcanoPageState extends State<VolcanoPage> {
  int? _level;
  String _query = '';

  LiveData get live => widget.live;

  List<Map<String, dynamic>> get _all =>
      ((live.status?.body['volcanoes'] as List?) ?? [])
          .cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> _at(int level) =>
      _all.where((v) => v['level'] == level).toList();

  String _readText() => [
    for (final l in [4, 3, 2])
      if (_at(l).isNotEmpty)
        '${_at(l).first['status']}: ${_at(l).map((v) => v['name']).join(', ')}.',
    'Diperbarui ${live.updated}.',
    if (live.notCurrent) 'Data tidak terkini.',
    'Sumber: MAGMA Indonesia, PVMBG. GEOSIGA bukan kanal peringatan resmi.',
  ].join(' ');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Gunung Api'),
      actions: [ReadPageButton(text: () async => _readText())],
    ),
    body: ListenableBuilder(
      listenable: live,
      builder: (context, _) {
        if (live.status != null) return _list(context);
        return Center(
          child: live.failed
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Data gunung api tidak tersedia. Periksa koneksi.',
                  ),
                )
              : const CircularProgressIndicator(),
        );
      },
    ),
  );

  Widget _list(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final q = _query.trim().toLowerCase();
    final shown = [
      for (final v in _all)
        if ((_level == null || v['level'] == _level) &&
            '${v['name']}'.toLowerCase().contains(q))
          v,
    ];
    return RefreshIndicator(
      onRefresh: live.refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              for (final (i, l) in const [4, 3, 2, 1].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Appear(
                    order: i,
                    child: _LevelTile(
                      level: l,
                      count: _at(l).length,
                      selected: _level == l,
                      onTap: () =>
                          setState(() => _level = _level == l ? null : l),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              labelText: 'Cari gunung api',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Diperbarui ${live.updated}${live.notCurrent ? ' · TIDAK TERKINI' : ''}\n'
            'Sumber: MAGMA Indonesia, PVMBG · bukan kanal peringatan resmi',
            style: t.bodySmall,
          ),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Tidak ada gunung api yang cocok.',
                style: t.bodyLarge,
              ),
            ),
          for (final v in shown)
            Card(
              child: ListTile(
                minVerticalPadding: 12,
                leading: CircleAvatar(
                  backgroundColor: Palette.level[v['level']] ?? Palette.inkSoft,
                  foregroundColor: Palette.onLevel((v['level'] as num).toInt()),
                  child: Text(
                    _numerals[v['level']] ?? '?',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                title: Text('${v['name']}', style: t.titleMedium),
                subtitle: Text(
                  '${v['status']}\nBerlaku sejak ${fmtDate(v['valid_from'])}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.level,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final int level, count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final fg = Palette.onLevel(level);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Palette.level[level],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: selected
              ? const BorderSide(color: Palette.ink, width: 3)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Column(
              children: [
                CountUp(count, style: t.headlineMedium?.copyWith(color: fg)),
                Text(
                  'Level ${_numerals[level]}',
                  textAlign: TextAlign.center,
                  style: t.bodySmall?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
