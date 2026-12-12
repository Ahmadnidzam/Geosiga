import 'package:flutter/material.dart';
import 'package:geosiga_map/geosiga_map.dart';

import '../../core/format.dart';
import '../../core/geosiga_api.dart';
import '../../core/hazard_kind.dart';
import '../../core/live_data.dart';
import '../../core/open_link.dart';
import '../../core/theme.dart';

/// Peta tab (UI-07): all of Indonesia, online. Every volcano, active alert,
/// PVMBG zone layer and pemda assembly point as published; no routes, those
/// belong to the Evakuasi tab.
class NationalMapPage extends StatefulWidget {
  const NationalMapPage({
    super.key,
    required this.live,
    required this.onAlert,
    this.menu,
  });

  final LiveData live;
  final ValueChanged<Map<String, dynamic>> onAlert;
  final Widget Function(Future<String> Function() readText)? menu;

  @override
  State<NationalMapPage> createState() => _NationalMapPageState();
}

class _NationalMapPageState extends State<NationalMapPage> {
  final _camera = MapController();
  Map<String, dynamic>? _zones; // hazard-map: layers, zooms, source
  Payload? _extra; // map: weather polygons and assembly points
  String? _problem;
  final _shown = <String>{'krb', 'rekomendasi'};
  final _kinds = {...HazardKind.values};
  bool _points = true;

  /// Layers with a tile that did not load: said out loud, because a missing
  /// tile looks the same as "no zone here".
  final _broken = <String>{};

  static final _indonesia = LatLngBounds(
    const LatLng(-11.5, 94.5),
    const LatLng(6.5, 141.5),
  );

  static const _osm = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  LiveData get live => widget.live;
  GeosigaApi get api => widget.live.api;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _problem = null;
      _broken.clear();
    });
    try {
      // Straight from the server: zones are only shown while online (8.4).
      final zones = await api.send('GET', 'hazard-map');
      if (mounted) setState(() => _zones = zones);
    } on Exception {
      if (mounted) {
        setState(() {
          _zones = null;
          _problem = 'Zona PVMBG belum bisa dimuat. Peta ini perlu internet.';
        });
      }
    }
    try {
      final extra = await api.load('map');
      if (mounted) setState(() => _extra = extra);
    } on Exception {
      // Weather areas and assembly points stay off the map; the footer says so.
      if (mounted) setState(() => _extra = null);
    }
  }

  List<Map<String, dynamic>> get _layers =>
      ((_zones?['layers'] as List?) ?? []).cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> _list(Object? raw) =>
      ((raw as List?) ?? []).cast<Map<String, dynamic>>();

  static LatLng? _at(Map<String, dynamic> m) {
    final lat = m['latitude'], lng = m['longitude'];
    return lat is num && lng is num
        ? LatLng(lat.toDouble(), lng.toDouble())
        : null;
  }

  LatLng? get _me {
    final q = live.session.alertsQuery;
    if (q == null) return null;
    final p = Uri.splitQueryString(q);
    return LatLng(double.parse(p['lat']!), double.parse(p['lng']!));
  }

  String _readText() => [
    'Peta Indonesia.',
    for (final k in HazardKind.values)
      '${k.label}: ${live.active.where((a) => a['kind'] == k.key).length} peringatan aktif.',
    'Daftar lengkapnya ada di tab Waspada dan halaman Gunung Api.',
    if (live.notCurrent) 'Data tidak terkini.',
    'Sumber: MAGMA Indonesia, PVMBG, dan BMKG. GEOSIGA bukan kanal peringatan resmi.',
  ].join(' ');

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Peta Risiko'),
      actions: [?widget.menu?.call(() async => _readText())],
    ),
    body: ListenableBuilder(
      listenable: live,
      builder: (context, _) => Column(
        children: [
          Expanded(child: Stack(children: [_map(), _buttons(), _notice()])),
          _Footer(_footText()),
        ],
      ),
    ),
  );

  Widget _map() {
    final maxZoom = (_zones?['max_zoom'] as num?)?.toInt() ?? 13;
    final minZoom = (_zones?['min_zoom'] as num?)?.toInt() ?? 4;
    final tiers = {for (final a in live.active) a['id']: a};
    final me = _me;
    return FlutterMap(
      mapController: _camera,
      options: MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: _indonesia,
          padding: const EdgeInsets.all(8),
        ),
        minZoom: 3,
        maxZoom: 17,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: _osm,
          userAgentPackageName: 'id.geosiga.geosiga',
        ),
        for (final l in _layers)
          if (_shown.contains(l['key']))
            Opacity(
              key: ValueKey(l['key']),
              opacity: 0.6,
              child: TileLayer(
                urlTemplate: api.url('${l['tile_path']}'),
                userAgentPackageName: 'id.geosiga.geosiga',
                minNativeZoom: minZoom,
                maxNativeZoom: maxZoom,
                // The server has no zones beyond Indonesia and answers with an
                // error there, which must not read as a failed zone.
                tileBounds: _indonesia,
                // No disk cache: an old zone must not come back as current.
                tileProvider: NetworkTileProvider(
                  cachingProvider: const DisabledMapCachingProvider(),
                ),
                errorTileCallback: (_, _, _) => _tileFailed('${l['key']}'),
              ),
            ),
        if (_kinds.contains(HazardKind.weather))
          PolygonLayer(
            polygons: [
              for (final w in _list(_extra?.body['weather']))
                for (final ring in (w['polygons'] as List))
                  Polygon(
                    points: [
                      for (final p in (ring as List))
                        LatLng(
                          (p[0] as num).toDouble(),
                          (p[1] as num).toDouble(),
                        ),
                    ],
                    color: _tierColor(w['tier']).withValues(alpha: 0.25),
                    borderColor: _tierColor(w['tier']),
                    borderStrokeWidth: 1.5,
                  ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (_points)
              for (final p in _list(_extra?.body['assembly_points']))
                if (_at(p) case final at?)
                  _pin(
                    at,
                    Icons.flag,
                    const Color(0xFF1F6B3A),
                    'Titik kumpul ${p['name']}',
                    () => _showPoint(p),
                  ),
            if (_kinds.contains(HazardKind.volcano))
              // Highest level last, so it is drawn on top.
              for (final v in [
                ..._list(live.status?.body['volcanoes']),
              ]..sort((a, b) => (a['level'] as num).compareTo(b['level'])))
                if (_at(v) case final at?)
                  _pin(
                    at,
                    Icons.volcano,
                    Palette.level[v['level']] ?? Palette.inkSoft,
                    '${v['name']}, ${v['status']}',
                    () => _showVolcano(v),
                    small: v['level'] == 1,
                  ),
            for (final a in tiers.values)
              if (a['kind'] != 'volcano' &&
                  a['kind'] != 'weather' &&
                  _kinds.contains(HazardKind.of(a['kind'])))
                if (_at(a) case final at?)
                  _pin(
                    at,
                    HazardKind.of(a['kind']).icon,
                    _tierColor(a['tier']),
                    '${a['title']}',
                    () => _showAlert(a),
                  ),
            if (me != null)
              Marker(
                point: me,
                width: 26,
                height: 26,
                child: Semantics(
                  label: 'Perkiraan posisi Anda',
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2F6FD6),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _tileFailed(String key) {
    if (_broken.contains(key)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _broken.add(key));
    });
  }

  static Color _tierColor(Object? tier) =>
      Palette.level[((tier as num?)?.toInt() ?? 1).clamp(1, 3) + 1]!;

  static Marker _pin(
    LatLng at,
    IconData icon,
    Color color,
    String label,
    VoidCallback onTap, {
    bool small = false,
  }) {
    final size = small ? 22.0 : 32.0;
    return Marker(
      point: at,
      width: 44,
      height: 44,
      child: Semantics(
        label: label,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(color: Color(0x55000000), blurRadius: 3),
                ],
              ),
              child: Icon(
                icon,
                size: size * 0.6,
                color: color == Palette.level[2] || color == Palette.level[3]
                    ? Palette.ink
                    : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttons() => Positioned(
    right: 12,
    top: 12,
    child: Column(
      children: [
        _MapButton(Icons.layers_outlined, 'Lapisan dan legenda', _showLayers),
        const SizedBox(height: 10),
        _MapButton(Icons.my_location, 'Ke posisi saya', () {
          final me = _me;
          if (me != null) {
            _camera.move(me, 11);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Lokasi Anda belum didapat.')),
            );
          }
        }),
        const SizedBox(height: 10),
        _MapButton(
          Icons.zoom_out_map,
          'Seluruh Indonesia',
          () => _camera.fitCamera(CameraFit.bounds(bounds: _indonesia)),
        ),
      ],
    ),
  );

  Widget _notice() {
    final broken = _broken.any(_shown.contains);
    final text =
        _problem ??
        (broken
            ? 'Sebagian zona PVMBG belum termuat. Bagian tanpa warna belum tentu di luar zona.'
            : null);
    if (text == null) return const SizedBox.shrink();
    return Positioned(
      left: 12,
      right: 76,
      top: 12,
      child: Semantics(
        liveRegion: true,
        child: Card(
          margin: EdgeInsets.zero,
          color: Palette.dangerWash,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text, style: Theme.of(context).textTheme.bodyMedium),
                TextButton(onPressed: _load, child: const Text('Muat ulang')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _footText() => [
    'Status diperbarui ${live.updated}${live.notCurrent ? ' · TIDAK TERKINI' : ''}',
    if (_extra == null)
      'Wilayah cuaca dan titik kumpul belum termuat'
    else if (_extra!.notCurrent)
      'Wilayah cuaca dan titik kumpul TIDAK TERKINI, tersimpan ${fmtTime(_extra!.savedAt.toIso8601String())}',
    'Sumber: MAGMA Indonesia, PVMBG; BMKG · bukan kanal peringatan resmi',
  ].join('\n');

  // --- details ----------------------------------------------------------

  void _sheet(String title, List<String> lines, {Widget? action}) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) {
        final t = Theme.of(c).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: t.titleLarge),
                const SizedBox(height: 8),
                Text(lines.join('\n'), style: t.bodyLarge),
                if (action != null) ...[const SizedBox(height: 16), action],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showVolcano(Map<String, dynamic> v) => _sheet('Gunung ${v['name']}', [
    '${v['status']}',
    'Berlaku sejak ${fmtDate(v['valid_from'])}',
    'Sumber: MAGMA Indonesia, PVMBG · diperbarui ${live.updated}${live.notCurrent ? ' · TIDAK TERKINI' : ''}',
  ]);

  void _showPoint(Map<String, dynamic> p) => _sheet('${p['name']}', [
    'Titik kumpul dari pemda ${p['region'] ?? ''}',
    if (p['description'] != null) '${p['description']}',
  ]);

  void _showAlert(Map<String, dynamic> a) => _sheet(
    '${a['title']}',
    [
      if (a['official_level'] != null) 'Status resmi: ${a['official_level']}',
      'Sumber: ${a['source'] == 'BMKG' ? 'BMKG' : 'MAGMA Indonesia, PVMBG'} · terbit ${fmtTime(a['published_at'])}${live.notCurrent ? ' · TIDAK TERKINI' : ''}',
    ],
    action: FilledButton(
      onPressed: () {
        Navigator.of(context).pop();
        widget.onAlert(a);
      },
      child: const Text('Lihat langkah'),
    ),
  );

  Future<void> _showLayers() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => StatefulBuilder(
      builder: (c, redraw) {
        final t = Theme.of(c).textTheme;
        void change(VoidCallback f) {
          setState(f);
          redraw(() {});
        }

        Widget level(int l, String name) => Padding(
          padding: const EdgeInsets.only(right: 14, bottom: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(radius: 8, backgroundColor: Palette.level[l]),
              const SizedBox(width: 6),
              Text(name, style: t.bodyMedium),
            ],
          ),
        );

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.92,
          builder: (c, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text('Kejadian', style: t.titleLarge),
              for (final k in HazardKind.values)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(k.icon, color: Palette.brand),
                  title: Text(k.label),
                  value: _kinds.contains(k),
                  onChanged: (v) =>
                      change(() => v ? _kinds.add(k) : _kinds.remove(k)),
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.flag, color: Color(0xFF1F6B3A)),
                title: const Text('Titik kumpul pemda'),
                value: _points,
                onChanged: (v) => change(() => _points = v),
              ),
              const SizedBox(height: 8),
              Text('Warna gunung api (status resmi)', style: t.titleMedium),
              const SizedBox(height: 6),
              Wrap(
                children: [
                  level(1, 'Level I (Normal)'),
                  level(2, 'Level II (Waspada)'),
                  level(3, 'Level III (Siaga)'),
                  level(4, 'Level IV (Awas)'),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Warna kejadian lain (tingkat GEOSIGA)',
                style: t.titleMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                children: [
                  level(2, 'Perhatian'),
                  level(3, 'Bersiap'),
                  level(4, 'Darurat'),
                ],
              ),
              const Divider(height: 28),
              Text('Zona PVMBG', style: t.titleLarge),
              if (_layers.isEmpty)
                Text('Belum bisa dimuat.', style: t.bodyLarge),
              for (final l in _layers) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${l['label']}'),
                  value: _shown.contains(l['key']),
                  onChanged: (v) => change(
                    () =>
                        v ? _shown.add('${l['key']}') : _shown.remove(l['key']),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Image.network(
                    api.url('${l['legend_path']}'),
                    semanticLabel: 'Legenda ${l['label']} dari PVMBG',
                    errorBuilder: (_, _, _) =>
                        Text('Legenda belum bisa dimuat.', style: t.bodySmall),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                '${(_zones?['meta'] as Map?)?['source'] ?? 'Sumber: MAGMA Indonesia, PVMBG'}. '
                '${(_zones?['meta'] as Map?)?['disclaimer'] ?? ''}',
                style: t.bodySmall,
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _MapButton extends StatelessWidget {
  const _MapButton(this.icon, this.label, this.onPressed);

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.sheet,
    elevation: 3,
    shape: const CircleBorder(),
    child: IconButton(
      iconSize: 26,
      constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
      tooltip: label,
      icon: Icon(icon, color: Palette.ink),
      onPressed: onPressed,
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Container(
      width: double.infinity,
      color: Palette.sheet,
      // Right side stays free for the floating assistant.
      padding: const EdgeInsets.fromLTRB(16, 8, 92, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: style),
          InkWell(
            onTap: () =>
                openLink(context, 'https://www.openstreetmap.org/copyright'),
            child: Text(
              'Peta dasar © OpenStreetMap contributors',
              style: style?.copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }
}
