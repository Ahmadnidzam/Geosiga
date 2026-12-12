import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geosiga_map/geosiga_map.dart';

import '../../core/a11y.dart';
import '../../core/area_pack.dart';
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
    this.drill,
    this.notCurrent = false,
    this.title = 'Checklist Aksi',
    this.menu,
  });

  final Map<String, dynamic> alert;

  /// Training mode (MB-08): real Magelang data with a practice position in the
  /// danger zone. Every screen says SIMULASI.
  final EvacPackage? drill;

  bool get simulation => drill != null;

  /// The alert comes from a stored copy, not fresh data (Technical Provisions 8.4).
  final bool notCurrent;

  final String title;

  /// Top-right menu when shown as a tab (UI-04).
  final Widget Function(Future<String> Function() readText)? menu;

  @override
  State<ActionPage> createState() => _ActionPageState();
}

class _ActionPageState extends State<ActionPage> {
  final _tts = FlutterTts();
  EvacPackage? _package;
  MapAssets? _map;
  LatLng? _me;
  bool _located = false;
  bool _zonesKnown = false;
  List<RouteOption> _options = const [];
  bool _inZone = false;
  String? _routeNote;
  bool _routing = false;

  /// Highest tier opens on the red alarm screen until the user taps "Saya Mengerti".
  bool _acknowledged = false;

  Map<String, dynamic> get a => widget.alert;
  int get tier => (a['tier'] as num?)?.toInt() ?? 1;

  @override
  void initState() {
    super.initState();
    _load(first: true);
    // Roads and zones may arrive while the page is open (MB-18).
    if (!widget.simulation) {
      EvacPackage.changed.addListener(_load);
      AreaPack.status.addListener(_redraw);
    }
  }

  void _redraw() => setState(() {});

  @override
  void dispose() {
    EvacPackage.changed.removeListener(_load);
    AreaPack.status.removeListener(_redraw);
    _tts.stop();
    super.dispose();
  }

  Future<void> _load({bool first = false}) async {
    final package = widget.drill ?? await EvacPackage.load();
    if (!mounted) return;
    setState(() => _package = package);
    if (first && A11y.autoRead.value) _speak();
    final LatLng? me;
    if (widget.simulation) {
      me = EvacPackage.drillPoint;
    } else {
      final pos = await currentPosition();
      me = pos == null ? _me : LatLng(pos.latitude, pos.longitude);
    }
    final map = me == null || _stepsOnly ? null : await MapAssets.forPoint(me);
    if (!mounted) return;
    setState(() {
      _map = map;
      _me = me;
      _located = true;
    });
    await _computeRoute();
  }

  /// A drill always happens inside the Merapi zone, whatever the scenario, so
  /// every one gets a route out of it.
  String get _routeKind => widget.simulation ? 'volcano' : '${a['kind']}';

  /// Tsunami drill: the practice position is on a mountain and GEOSIGA has no
  /// tsunami zones, so any route would teach the wrong thing.
  bool get _stepsOnly =>
      widget.simulation && a['kind'] == 'earthquake' && tier >= 3;

  String get _scope => widget.simulation ? EvacPackage.drillScope : '';

  RouteOption? get _best => _options.isEmpty ? null : _options.first;
  RouteResult? get _route => _best?.route;

  /// Pemda points first, else the computed safe point, around PVMBG zones.
  Future<void> _computeRoute() async {
    final me = _me, map = _map, package = _package;
    if (me == null || map == null || package == null) return;
    setState(() => _routing = true);
    final options = await EvacRoutes.plan(
      package,
      map,
      me,
      kind: _routeKind,
      scope: _scope,
    );
    final inZone = await EvacRoutes.insideZone(me, scope: _scope);
    final known = await EvacRoutes.zonesKnown(me, scope: _scope);
    if (!mounted) return;
    setState(() {
      _zonesKnown = known;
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
          kind: _routeKind,
          simulation: widget.simulation,
        ),
      ),
    );
  }

  /// Steps on screen: pemda guides for this hazard replace the system's.
  List<String> get _steps {
    final pemda = _package?.pemdaStepsFor(a) ?? const [];
    if (pemda.isNotEmpty) {
      return [for (final x in pemda) '${x['title']}. ${x['body']}'];
    }
    return ((_package?.guidanceFor(a)?['steps'] as List?) ?? []).cast<String>();
  }

  /// Everything "Bacakan" says.
  String _readText() {
    final steps = _steps;
    return [
      if (widget.simulation) 'Ini simulasi, bukan peringatan sungguhan.',
      '${a['title']}.',
      if (a['official_level'] != null) 'Status resmi: ${a['official_level']}.',
      if (widget.notCurrent) 'Data tidak terkini.',
      for (var i = 0; i < steps.length; i++) 'Langkah ${i + 1}. ${steps[i]}',
      if (_route != null)
        'Tujuan: ${_best?.name}, sekitar ${(_route!.metres / 1000).toStringAsFixed(1)} kilometer.',
    ].join(' ');
  }

  Future<void> _speak() async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(A11y.speechRate.value);
    await _tts.speak(_readText());
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final g = _package?.guidanceFor(a);
    final steps = _steps;
    final fromPemda = _package?.pemdaStepsFor(a).isNotEmpty ?? false;
    final prepare = _package?.prepareFor(a);
    // General pemda guides; those for this hazard are the steps themselves.
    final guides = (_package?.localGuides ?? [])
        .where((x) => x['kind'] == null)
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
        title: Text(widget.simulation ? 'SIMULASI · Tindakan' : widget.title),
        actions: [?widget.menu?.call(() async => _readText())],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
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
                      onPressed: _speak,
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Bacakan'),
                    ),
                  ],
                ),
                if (steps.isEmpty)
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
                    fromPemda
                        ? 'Arahan pemda/BPBD ${_package?.region?['name'] ?? 'setempat'}.'
                        : '${g?['label'] ?? ''}',
                    style: t.bodySmall,
                  ),
                  if (!fromPemda && g != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _showStepSources(g),
                        child: const Text('Lihat sumber langkah'),
                      ),
                    ),
                ],
                if (prepare != null) _Prepare(prepare),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text('Menuju titik aman', style: t.titleLarge),
                ),
                const SizedBox(height: 8),
                Text(_routeSummary(), style: t.bodyLarge),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_map != null) ...[
            SizedBox(
              height: 240,
              child: Semantics(
                button: true,
                label: 'Buka peta rute layar penuh',
                child: GestureDetector(
                  onTap: _openRoute,
                  child: AbsorbPointer(
                    child: GeosigaMapView(
                      // The camera is set once, so start again with a route.
                      key: ObjectKey(_route),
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
                onPressed: _openRoute,
                icon: const Icon(Icons.directions),
                label: const Text('Lihat rute dan petunjuk arah'),
              ),
            ),
          ],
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
      ? 'Skenario dan posisi latihan buatan GEOSIGA, bukan data MAGMA Indonesia (PVMBG) maupun BMKG. '
            '${_stepsOnly ? '' : 'Peta zona, jalan, dan arahannya memakai data Kabupaten Magelang. '}'
            'Arahan mengikuti petugas pada kejadian sungguhan.'
      : '${widget.notCurrent ? 'DATA TIDAK TERKINI: status bisa sudah berubah. ' : ''}'
            // As a tab, the line above the navigation bar has the rest.
            '${widget.menu != null ? 'Terbit ${fmtTime(a['published_at'])}.' : 'Sumber: ${a['source'] == 'BMKG' ? 'BMKG' : 'MAGMA Indonesia, PVMBG'} · terbit ${fmtTime(a['published_at'])} · bukan kanal peringatan resmi PVMBG.'}';

  /// What the steps were written from; every AI step cites one of these.
  void _showStepSources(Map<String, dynamic> g) {
    final sources = ((g['sources'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    final list = sources.isEmpty
        ? [(g['source'], g['source_url'])]
        : [for (final s in sources) (s['label'], s['url'])];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Langkah ini disusun dari')),
            for (final (label, url) in list)
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text('${label ?? '-'}'),
                trailing: url == null ? null : const Icon(Icons.open_in_new),
                onTap: url == null ? null : () => openLink(context, '$url'),
              ),
          ],
        ),
      ),
    );
  }

  String _routeSummary() {
    const follow =
        'Ikuti langkah di atas dan arahan petugas, atau telepon 112.';
    if (_stepsOnly) {
      return 'Latihan ini tanpa rute: posisi latihan ada di gunung, bukan di pantai, dan GEOSIGA belum punya peta zona tsunami. '
          'Pada kejadian sungguhan, segera ke tempat tinggi dan ikuti arahan petugas.';
    }
    if (!_located) return 'Mencari lokasi Anda...';
    if (_me == null) {
      return 'Lokasi Anda belum didapat. Nyalakan GPS untuk melihat rute.';
    }
    if (_map == null) {
      if (a['kind'] == 'weather') {
        return 'Peringatan cuaca tidak disertai rute. $follow';
      }
      return AreaPack.status.value == AreaStatus.preparing
          ? 'Menyiapkan peta jalan dan zona di sekitar Anda. Pertama kali bisa beberapa menit; langkah di atas sudah bisa diikuti.'
          : 'Peta jalan untuk lokasi ini belum tersedia di HP, jadi rute belum bisa dibuat. $follow';
    }
    if (_routing) return 'Menghitung rute di HP...';
    if (_options.isEmpty) {
      final why = EvacRoutes.noDestination(
        kind: _routeKind,
        known: _zonesKnown,
        inside: _inZone,
      );
      return '$why $follow';
    }
    if (_route != null) {
      final r = _route!;
      return '${_best?.name}: ${fmtMetres(r.metres)}, sekitar ${r.duration.inMinutes} menit '
          'jalan kaki. '
          '${offRoadNote(r, _me!)}'
          '${zoneNote(r, inside: _inZone, known: _zonesKnown)} '
          '${_best!.computed ? '${EvacRoutes.safeNote} ' : ''}'
          '${widget.simulation && a['kind'] != 'volcano' ? 'Tujuan ini untuk latihan; pada kejadian sungguhan ikuti titik kumpul dan arahan petugas. ' : ''}'
          'Jalan bisa tertutup, ikuti petugas.';
    }
    return '${_best?.name ?? 'Titik kumpul'}: ${_routeNote ?? ''}';
  }
}

/// Collapsible list of what to prepare, from the stored template.
class _Prepare extends StatelessWidget {
  const _Prepare(this.template);

  final Map<String, dynamic> template;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: const Icon(Icons.backpack_outlined, color: Palette.brand),
        title: Text('Yang perlu disiapkan', style: t.titleMedium),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in (template['steps'] as List? ?? []))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('• $s', style: t.bodyLarge),
            ),
          Text(
            template['is_example'] == true
                ? 'CONTOH templat, belum disahkan.'
                : 'Templat arahan.',
            style: t.bodySmall,
          ),
        ],
      ),
    );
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
