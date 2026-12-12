import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geosiga_map/geosiga_map.dart';

import '../../core/a11y.dart';
import '../../core/evac_package.dart';
import '../../core/evac_route.dart';
import '../../core/format.dart';
import '../../core/location.dart';
import '../../core/map_assets.dart';
import '../../core/open_link.dart';
import '../../core/theme.dart';
import '../route/route_page.dart';
import 'emergency_view.dart';

/// Action popup (MB-03): what to do now for one alert, from the offline
/// package, with a map and an on-device route to the nearest assembly point.
class ActionPage extends StatefulWidget {
  const ActionPage({
    super.key,
    required this.alert,
    this.simulation = false,
    this.notCurrent = false,
  });

  final Map<String, dynamic> alert;

  /// Training mode (MB-08): every screen says SIMULASI.
  final bool simulation;

  /// The alert comes from a stored copy, not fresh data (Technical Provisions 8.4).
  final bool notCurrent;

  @override
  State<ActionPage> createState() => _ActionPageState();
}

class _ActionPageState extends State<ActionPage> {
  final _tts = FlutterTts();
  EvacPackage? _package;
  MapAssets? _map;
  LatLng? _me;
  List<RouteOption> _options = const [];
  bool _inZone = false;
  String? _routeNote;
  TravelMode _mode = TravelMode.walk;
  bool _routing = false;

  /// Highest tier opens on the red alarm screen until the user taps "Saya Mengerti".
  bool _acknowledged = false;

  Map<String, dynamic> get a => widget.alert;
  int get tier => (a['tier'] as num?)?.toInt() ?? 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final package = await EvacPackage.load();
    setState(() => _package = package);
    if (A11y.autoRead.value) _speak(package.guidanceFor(a));
    final map = await MapAssets.load()
        .then<MapAssets?>((m) => m)
        .catchError((Object _) => null);
    final pos = await currentPosition();
    if (!mounted) return;
    setState(() {
      _map = map;
      _me = pos == null ? null : LatLng(pos.latitude, pos.longitude);
    });
    await _computeRoute();
  }

  RouteOption? get _best => _options.isEmpty ? null : _options.first;
  RouteResult? get _route => _best?.route;

  /// Best of the three nearest assembly points, around PVMBG zones (MB-14).
  Future<void> _computeRoute() async {
    final me = _me, map = _map, package = _package;
    if (me == null || map == null || package == null) return;
    setState(() => _routing = true);
    final options = await EvacRoutes.plan(package, map, me, _mode);
    final inZone = await EvacRoutes.insideZone(me);
    if (!mounted) return;
    setState(() {
      _inZone = inZone;
      _routing = false;
      _options = options;
      _routeNote = options.isNotEmpty && options.first.route == null
          ? StraightLine(me, options.first.point).describe()
          : null;
    });
  }

  void _openRoute() {
    final me = _me, map = _map, package = _package;
    if (me == null || map == null || package == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoutePage(
          package: package,
          map: map,
          me: me,
          simulation: widget.simulation,
        ),
      ),
    );
  }

  Future<void> _speak(Map<String, dynamic>? g) async {
    final steps = ((g?['steps'] as List?) ?? []).cast<String>();
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(A11y.speechRate.value);
    await _tts.speak(
      [
        if (widget.simulation) 'Ini simulasi, bukan peringatan sungguhan.',
        '${a['title']}.',
        if (a['official_level'] != null)
          'Status resmi: ${a['official_level']}.',
        for (var i = 0; i < steps.length; i++) 'Langkah ${i + 1}. ${steps[i]}',
        if (_route != null)
          'Titik kumpul tujuan: ${_best?.name}, sekitar ${(_route!.metres / 1000).toStringAsFixed(1)} kilometer.',
      ].join(' '),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = _package?.guidanceFor(a);
    final steps = ((g?['steps'] as List?) ?? []).cast<String>();
    final guides = (_package?.localGuides ?? [])
        .where((x) => x['kind'] == null || x['kind'] == a['kind'])
        .toList();
    if (tier >= 3 && !_acknowledged) {
      return EmergencyView(
        alert: a,
        steps: steps,
        simulation: widget.simulation,
        footer:
            '$_footer Tersedia tanpa sinyal: paket tersimpan otomatis di HP.',
        onAcknowledge: () => setState(() => _acknowledged = true),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.simulation ? 'SIMULASI · Tindakan' : 'Checklist Aksi',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          _Header(alert: a, tier: tier, simulation: widget.simulation),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('Langkah', style: t.titleLarge),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _speak(g),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Bacakan'),
                    ),
                  ],
                ),
                if (g == null)
                  Text(
                    'Langkah untuk jenis peringatan ini belum tersimpan. Ikuti arahan petugas dan BPBD setempat.',
                    style: t.bodyLarge,
                  )
                else ...[
                  for (var i = 0; i < steps.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: i == steps.length - 1
                          ? null
                          : const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: Palette.rule),
                              ),
                            ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Palette.brand,
                            size: 32,
                            semanticLabel: 'Langkah ${i + 1}',
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              steps[i],
                              style: t.bodyLarge?.copyWith(
                                fontSize: 19,
                                color: Palette.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    '${g['label'] ?? ''} Sumber: ${g['source'] ?? '-'}',
                    style: t.bodySmall,
                  ),
                  if (g['source_url'] != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            openLink(context, '${g['source_url']}'),
                        child: const Text('Buka sumber templat'),
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text('Menuju titik aman', style: t.titleLarge),
                ),
                const SizedBox(height: 8),
                SegmentedButton<TravelMode>(
                  segments: const [
                    ButtonSegment(
                      value: TravelMode.walk,
                      label: Text('Jalan kaki'),
                      icon: Icon(Icons.directions_walk),
                    ),
                    ButtonSegment(
                      value: TravelMode.motor,
                      label: Text('Motor'),
                      icon: Icon(Icons.two_wheeler),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) {
                    setState(() => _mode = s.first);
                    _computeRoute();
                  },
                ),
                const SizedBox(height: 8),
                Text(_routeSummary(), style: t.bodyLarge),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 240,
            child: _map == null
                ? const Center(child: CircularProgressIndicator())
                : Semantics(
                    button: true,
                    label: 'Buka peta rute layar penuh',
                    child: GestureDetector(
                      onTap: _openRoute,
                      child: AbsorbPointer(
                        child: GeosigaMapView(
                          base: _map!.base,
                          center: _me,
                          route: _route,
                          interactive: false,
                          points: [
                            if (_best != null)
                              MapPoint(
                                _best!.point,
                                MapPointKind.destination,
                                _best!.name,
                              ),
                            if (_me != null)
                              MapPoint(_me!, MapPointKind.user, 'Anda'),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: _me == null || _map == null ? null : _openRoute,
              icon: const Icon(Icons.directions),
              label: const Text('Lihat rute dan petunjuk arah'),
            ),
          ),
          if (guides.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Panduan pemda setempat', style: t.titleLarge),
                  ),
                  for (final x in guides)
                    Card(
                      color: Palette.brandWash,
                      child: ListTile(
                        leading: const Icon(
                          Icons.lightbulb_outline,
                          color: Palette.brandDark,
                        ),
                        title: Text('${x['title']}', style: t.titleMedium),
                        subtitle: Text('${x['body']}'),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Palette.danger,
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: () => openLink(context, 'tel:112'),
              icon: const Icon(Icons.call),
              label: const Text('Telepon 112'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(_footer, style: t.bodySmall),
          ),
        ],
      ),
    );
  }

  String get _footer => widget.simulation
      ? 'Skenario latihan buatan GEOSIGA, bukan data MAGMA Indonesia (PVMBG) maupun BMKG. '
            'Paket disimpan ${fmtTime(_package?.savedAt?.toIso8601String())}.'
      : '${widget.notCurrent ? 'DATA TIDAK TERKINI: status bisa sudah berubah. ' : ''}'
            'Sumber: ${a['source'] == 'BMKG' ? 'BMKG' : 'MAGMA Indonesia, PVMBG'} · terbit ${fmtTime(a['published_at'])}. '
            'Paket disimpan ${fmtTime(_package?.savedAt?.toIso8601String())}. GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG; ikuti arahan petugas.';

  String _routeSummary() {
    if (_me == null) {
      return 'Lokasi Anda belum didapat. Nyalakan GPS untuk melihat rute.';
    }
    if (_routing) return 'Menghitung rute di HP...';
    if (_options.isEmpty) {
      return 'Tidak ada tujuan evakuasi: posisi Anda di luar zona PVMBG yang tersimpan (lebih dari 500 m), atau peta zona dan titik kumpul belum tersimpan. Ikuti arahan petugas.';
    }
    if (_route != null) {
      final r = _route!;
      return '${_best?.name}: ${fmtMetres(r.metres)}, sekitar ${r.duration.inMinutes} menit '
          '${_mode == TravelMode.walk ? 'jalan kaki' : 'naik motor'}. '
          '${zoneNote(r, inside: _inZone)} '
          '${_best!.computed ? '${EvacRoutes.safeNote} ' : ''}'
          'Rute mengikuti jalan OpenStreetMap; jalan bisa tertutup, ikuti petugas.';
    }
    return '${_best?.name ?? 'Titik kumpul'}: ${_routeNote ?? ''}';
  }
}

/// Alert header. Emergency (tier 3) pulses slowly (1 Hz, below seizure
/// thresholds) as a visual alarm for deaf users, unless reduced motion is on.
class _Header extends StatefulWidget {
  const _Header({
    required this.alert,
    required this.tier,
    required this.simulation,
  });

  final Map<String, dynamic> alert;
  final int tier;
  final bool simulation;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final calm = MediaQuery.of(context).disableAnimations;
    if (widget.tier >= 3 && !calm) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final level = widget.tier.clamp(1, 3) + 1;
    final bg = Palette.level[level]!;
    final fg = Palette.onLevel(level);
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        decoration: BoxDecoration(
          color: Color.lerp(bg, Palette.basalt, _pulse.value * 0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(16),
        child: child,
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_rounded, size: 44, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.simulation)
                    Text(
                      'SIMULASI · BUKAN PERINGATAN SUNGGUHAN',
                      style: t.titleMedium?.copyWith(
                        color: fg,
                        letterSpacing: 1.2,
                      ),
                    ),
                  Text(
                    ['', 'PERHATIAN', 'BERSIAP', 'DARURAT'][widget.tier.clamp(
                      1,
                      3,
                    )],
                    style: t.titleMedium?.copyWith(color: fg, letterSpacing: 2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.alert['title']}',
                    style: t.headlineMedium?.copyWith(color: fg),
                  ),
                  if (widget.alert['official_level'] != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Status resmi: ${widget.alert['official_level']}',
                      style: t.titleMedium?.copyWith(color: fg),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
