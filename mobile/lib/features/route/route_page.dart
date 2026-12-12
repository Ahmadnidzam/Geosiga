import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geosiga_map/geosiga_map.dart';

import '../../core/a11y.dart';
import '../../core/evac_package.dart';
import '../../core/evac_route.dart';
import '../../core/format.dart';
import '../../core/hazard_map.dart';
import '../../core/location.dart';
import '../../core/map_assets.dart';
import '../../core/theme.dart';

/// Evacuation route (MB-14), laid out like a common map app: full-screen map,
/// origin/destination card, a bottom sheet with time, distance
/// and turn-by-turn steps, my-location and layer buttons, and a "Mulai" mode
/// that follows the user and speaks each turn. Works offline: road graph and
/// PVMBG zone tiles are on the phone; zones are shown exactly as published.
class RoutePage extends StatefulWidget {
  const RoutePage({
    super.key,
    required this.package,
    required this.map,
    required this.me,
    this.kind = 'volcano',
    this.simulation = false,
  });

  final EvacPackage package;
  final MapAssets map;
  final LatLng me;

  /// Kind of the alert the route is for.
  final String kind;

  /// Drill: zones of the practice area, and "Mulai" walks the route by itself.
  final bool simulation;

  @override
  State<RoutePage> createState() => _RoutePageState();
}

class _RoutePageState extends State<RoutePage> {
  final _camera = MapController();
  final _tts = FlutterTts();
  late LatLng _me = widget.me;
  List<HazardLayer> _layers = const [];
  final _shown = <String>{'krb', 'rekomendasi'};
  List<RouteOption> _candidates = const [];
  int _pick = 0;
  bool _routing = true;
  bool _inZone = false;
  bool _zonesKnown = false;

  String get _scope => widget.simulation ? EvacPackage.drillScope : '';
  bool _navigating = false;
  int _stepIdx = 0;
  StreamSubscription<Position>? _follow;
  Timer? _walk;
  DateTime _lastReroute = DateTime(2000);

  RouteOption? get _sel => _candidates.isEmpty ? null : _candidates[_pick];
  RouteResult? get _route => _sel?.route;
  List<RouteStep> get _steps =>
      _route == null ? const [] : routeSteps(_route!, destination: _sel!.name);

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _follow?.cancel();
    _walk?.cancel();
    _tts.stop();
    super.dispose();
  }

  Future<void> _init() async {
    final layers = await HazardMapStore.load(scope: _scope);
    if (!mounted) return;
    setState(() => _layers = layers);
    await _compute();
  }

  /// Pemda points first, then the computed safe point; others stay as alternatives.
  Future<void> _compute() async {
    setState(() => _routing = true);
    final c = await EvacRoutes.plan(
      widget.package,
      widget.map,
      _me,
      kind: widget.kind,
      scope: _scope,
    );
    final inZone = await EvacRoutes.insideZone(_me, scope: _scope);
    final known = await EvacRoutes.zonesKnown(_me, scope: _scope);
    if (!mounted) return;
    // A recalculation on the way keeps the destination the user chose.
    final was = _navigating ? _sel : null;
    final same = was == null
        ? -1
        : c.indexWhere(
            (o) =>
                o.computed == was.computed &&
                (o.computed || o.point == was.point),
          );
    setState(() {
      _inZone = inZone;
      _zonesKnown = known;
      _candidates = c;
      _pick = same < 0 ? 0 : same;
      _routing = false;
      _stepIdx = 0;
    });
    if (!_navigating) _fit();
  }

  void _fit() {
    final pts = [_me, ...?_route?.points, if (_sel != null) _sel!.point];
    if (pts.length < 2) return;
    _camera.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(pts),
        padding: const EdgeInsets.fromLTRB(48, 200, 48, 300),
      ),
    );
  }

  Future<void> _say(String text) async {
    await _tts.setLanguage('id-ID');
    await _tts.setSpeechRate(A11y.speechRate.value);
    await _tts.speak(text);
  }

  void _start() {
    final steps = _steps;
    if (steps.isEmpty) return;
    setState(() {
      _navigating = true;
      _stepIdx = 0;
    });
    _camera.move(_me, 17);
    _say(
      '${widget.simulation ? 'Simulasi. ' : ''}${steps.first.text}, ${fmtMetres(steps.first.metres)}.',
    );
    if (widget.simulation) return _practise();
    if (devLocationActive) return; // pinned test location: do not follow GPS
    _follow = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen(_onMove, onError: (Object _) {});
  }

  void _stop() {
    _follow?.cancel();
    _follow = null;
    _walk?.cancel();
    setState(() {
      _navigating = false;
      if (widget.simulation) _me = widget.me;
    });
    _fit();
  }

  /// Drill only: moves the marker along the route in about a minute instead
  /// of following the phone.
  void _practise() {
    final points = _route!.points;
    const ticks = 200;
    const d = Distance();
    final perTick = _route!.metres / ticks;
    var at = 0;
    _walk = Timer.periodic(const Duration(milliseconds: 300), (_) {
      var left = perTick;
      while (at < points.length - 1 && left > 0) {
        left -= d.distance(points[at], points[at + 1]);
        at++;
        if (_reach(points[at])) break;
      }
      if (!_navigating) return; // arrived: _stop already reset the marker
      setState(() => _me = points[at]);
      _camera.move(_me, _camera.camera.zoom);
      if (at == points.length - 1) _stop();
    });
  }

  /// Announces the next instruction once [here] is at its place.
  bool _reach(LatLng here) {
    final steps = _steps;
    if (_stepIdx + 1 >= steps.length ||
        const Distance().as(LengthUnit.Meter, here, steps[_stepIdx + 1].at) >=
            20) {
      return false;
    }
    setState(() => _stepIdx++);
    final s = steps[_stepIdx];
    _say(
      s.turn == Turn.arrive
          ? s.text
          : '${s.text}, lalu ${fmtMetres(s.metres)}.',
    );
    if (s.turn == Turn.arrive) _stop();
    return true;
  }

  void _onMove(Position p) {
    if (!mounted) return;
    final here = LatLng(p.latitude, p.longitude);
    setState(() => _me = here);
    _camera.move(here, _camera.camera.zoom);
    if (_reach(here)) return;
    // Off the route by more than 60 m: compute again, at most every 20 s.
    final route = _route;
    if (route == null) return;
    final off = distanceToPath(here, route.points);
    if (off > 60 && DateTime.now().difference(_lastReroute).inSeconds > 20) {
      _lastReroute = DateTime.now();
      _say('Rute dihitung ulang.');
      _compute();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _route;
    final steps = _steps;
    return Scaffold(
      body: Stack(
        children: [
          GeosigaMapView(
            base: widget.map.base,
            controller: _camera,
            center: _me,
            zoom: 14,
            route: r,
            overlays: [
              for (final l in _layers)
                if (_shown.contains(l.key)) ...l.overlays(opacity: 0.55),
            ],
            points: [
              for (final c in _candidates)
                if (c != _sel) MapPoint(c.point, MapPointKind.assembly, c.name),
              if (_sel != null)
                MapPoint(_sel!.point, MapPointKind.destination, _sel!.name),
              MapPoint(_me, MapPointKind.user, 'Anda'),
            ],
            onTapPoint: (p) {
              final i = _candidates.indexWhere((c) => c.point == p.point);
              if (i >= 0 && !_navigating) setState(() => _pick = i);
            },
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _navigating && steps.isNotEmpty
                    ? _NextTurn(
                        step: steps[_stepIdx],
                        simulation: widget.simulation,
                      )
                    : _TopCard(
                        destination: _sel?.name,
                        simulation: widget.simulation,
                        onBack: () => Navigator.of(context).pop(),
                        onPickDestination: _candidates.length > 1
                            ? _chooseDestination
                            : null,
                      ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: MediaQuery.of(context).size.height * 0.34,
            child: Column(
              children: [
                _RoundButton(
                  icon: Icons.layers_outlined,
                  label: 'Lapisan peta zona bahaya',
                  onPressed: _showLayers,
                ),
                const SizedBox(height: 12),
                _RoundButton(
                  icon: Icons.my_location,
                  label: 'Ke posisi saya',
                  onPressed: () => _camera.move(_me, 16),
                ),
              ],
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.3,
            minChildSize: 0.16,
            maxChildSize: 0.85,
            builder: (context, scroll) => _Sheet(
              scroll: scroll,
              routing: _routing,
              route: r,
              steps: steps,
              current: _navigating ? _stepIdx : null,
              destination: _sel?.name,
              noPlaces: !_routing && _candidates.isEmpty,
              navigating: _navigating,
              onStart: _start,
              onStop: _stop,
              onRead: () => _say(
                [
                  if (r != null)
                    'Menuju ${_sel!.name}, ${fmtMetres(r.metres)}, sekitar ${r.duration.inMinutes} menit.',
                  for (final s in steps) '${s.text}, ${fmtMetres(s.metres)}.',
                ].join(' '),
              ),
              sources: _sourceText(),
              inZone: _inZone,
              zonesKnown: _zonesKnown,
              kind: widget.kind,
              me: _me,
            ),
          ),
        ],
      ),
    );
  }

  String _sourceText() {
    final zoneTimes = _layers
        .where((l) => _shown.contains(l.key))
        .map(
          (l) =>
              '${l.label}: diperbarui ${fmtTime(l.fetchedAt?.toIso8601String())}${l.stale ? ' (TIDAK TERKINI)' : ''}',
        );
    return [
      if (widget.simulation) 'SIMULASI, bukan peringatan sungguhan.',
      'Zona: Sumber: MAGMA Indonesia, PVMBG, ditampilkan apa adanya.',
      ...zoneTimes,
      if (_layers.isEmpty)
        'Peta zona belum tersimpan di HP; sambungkan internet sekali.',
      if (_sel?.computed ?? false) EvacRoutes.safeNote,
      'Jalan: © OpenStreetMap contributors. Rute dihitung di HP; jalan bisa tertutup, ikuti petugas.',
      'GEOSIGA bukan kanal peringatan resmi PVMBG.',
    ].join('\n');
  }

  Future<void> _chooseDestination() async {
    final i = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Pilih tujuan')),
            for (var i = 0; i < _candidates.length; i++)
              ListTile(
                minTileHeight: 56,
                leading: Icon(
                  i == _pick
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(_candidates[i].name),
                subtitle: Text(
                  _candidates[i].route == null
                      ? 'Tidak ada jalan yang terhubung'
                      : '${_candidates[i].route!.duration.inMinutes} menit · ${fmtMetres(_candidates[i].route!.metres)}'
                            '${_candidates[i].route!.zoneMetres > 0 ? ' · melewati zona bahaya' : ''}'
                            '${_candidates[i].computed ? ' · hitungan sistem' : ' · titik kumpul pemda'}',
                ),
                onTap: () => Navigator.pop(c, i),
              ),
          ],
        ),
      ),
    );
    if (i != null && mounted) {
      setState(() => _pick = i);
      _fit();
    }
  }

  Future<void> _showLayers() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'Zona bahaya PVMBG',
                style: Theme.of(c).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              const Text(
                'Rute selalu menghindari KRB II–III dan zona rekomendasi bila ada jalan lain, '
                'meski lapisannya disembunyikan. Zona ditampilkan apa adanya dari PVMBG.',
              ),
              if (_layers.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'Peta zona belum tersimpan di HP. Sambungkan internet sekali agar paket evakuasi terunduh.',
                  ),
                ),
              for (final l in _layers) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _shown.contains(l.key),
                  title: Text(l.label),
                  subtitle: Text(
                    '${switch (l.role) {
                      HazardRole.avoid => 'Rute menghindari zona ini',
                      HazardRole.penalty => 'Rute memilih jalan lain bila bisa',
                      HazardRole.show => 'Hanya ditampilkan',
                    }} · diperbarui ${fmtTime(l.fetchedAt?.toIso8601String())}${l.stale ? ' · TIDAK TERKINI' : ''}',
                  ),
                  onChanged: (v) {
                    set(() {});
                    setState(
                      () => v ? _shown.add(l.key) : _shown.remove(l.key),
                    );
                  },
                ),
                if (l.legend != null && _shown.contains(l.key))
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      label: 'Legenda ${l.label} dari PVMBG',
                      child: Image.memory(l.legend!, scale: 0.8),
                    ),
                  ),
              ],
              const SizedBox(height: 8),
              Text(
                'Sumber: MAGMA Indonesia, PVMBG',
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopCard extends StatelessWidget {
  const _TopCard({
    required this.destination,
    required this.simulation,
    required this.onBack,
    required this.onPickDestination,
  });

  final String? destination;
  final bool simulation;
  final VoidCallback onBack;
  final VoidCallback? onPickDestination;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      elevation: 3,
      color: Palette.sheet,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: onBack,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (simulation)
                        Text(
                          'SIMULASI',
                          style: t.labelLarge?.copyWith(
                            color: Palette.danger,
                            letterSpacing: 1.5,
                          ),
                        ),
                      Text(
                        'Dari: Lokasi Anda',
                        style: t.bodyMedium?.copyWith(color: Palette.inkSoft),
                      ),
                      InkWell(
                        onTap: onPickDestination,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Ke: ${destination ?? 'titik aman'}',
                                  style: t.titleMedium,
                                ),
                              ),
                              if (onPickDestination != null)
                                const Icon(
                                  Icons.swap_vert,
                                  semanticLabel: 'Ganti tujuan',
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Big next-turn banner while following the route.
class _NextTurn extends StatelessWidget {
  const _NextTurn({required this.step, required this.simulation});

  final RouteStep step;
  final bool simulation;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Card(
        color: Palette.accent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(turnIcon(step.turn), size: 48, color: Colors.white),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (simulation)
                      Text(
                        'SIMULASI',
                        style: t.labelLarge?.copyWith(color: Colors.white),
                      ),
                    Text(
                      step.text,
                      style: t.headlineSmall?.copyWith(color: Colors.white),
                    ),
                    if (step.turn != Turn.arrive)
                      Text(
                        'lalu ${fmtMetres(step.metres)}',
                        style: t.titleMedium?.copyWith(color: Colors.white),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.scroll,
    required this.routing,
    required this.route,
    required this.steps,
    required this.current,
    required this.destination,
    required this.noPlaces,
    required this.navigating,
    required this.onStart,
    required this.onStop,
    required this.onRead,
    required this.sources,
    required this.inZone,
    required this.zonesKnown,
    required this.kind,
    required this.me,
  });

  final LatLng me;
  final ScrollController scroll;
  final bool routing;
  final RouteResult? route;
  final List<RouteStep> steps;
  final int? current;
  final String? destination;
  final bool noPlaces;
  final bool navigating;
  final VoidCallback onStart, onStop, onRead;
  final String sources;
  final bool inZone, zonesKnown;
  final String kind;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = route;
    return Material(
      color: Palette.sheet,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Palette.rule,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (routing)
            const Row(
              children: [
                SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Menghitung rute di HP...'),
              ],
            )
          else if (noPlaces)
            Text(
              '${EvacRoutes.noDestination(kind: kind, known: zonesKnown, inside: inZone)} Ikuti arahan petugas atau telepon 112.',
              style: t.bodyLarge,
            )
          else if (r == null)
            Text(
              'Tidak ada jalan yang terhubung ke tujuan. Ikuti arahan petugas atau telepon 112.',
              style: t.bodyLarge,
            )
          else ...[
            Semantics(
              liveRegion: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${r.duration.inMinutes} menit ',
                      style: t.headlineMedium?.copyWith(color: Palette.accent),
                    ),
                    TextSpan(
                      text: '(${fmtMetres(r.metres)})',
                      style: t.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
            Text('ke $destination', style: t.titleMedium),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  r.zoneMetres > 0 || inZone
                      ? Icons.warning_amber
                      : Icons.verified_user_outlined,
                  color: r.zoneMetres > 0 || inZone
                      ? Palette.danger
                      : Palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${offRoadNote(r, me)}${zoneNote(r, inside: inZone, known: zonesKnown)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: navigating ? onStop : onStart,
                    icon: Icon(navigating ? Icons.close : Icons.navigation),
                    label: Text(navigating ? 'Berhenti' : 'Mulai'),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                  ),
                  onPressed: onRead,
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Bacakan'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Langkah', style: t.titleLarge),
            for (var i = 0; i < steps.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                selected: current == i,
                leading: Icon(turnIcon(steps[i].turn), size: 28),
                title: Text(steps[i].text, style: t.bodyLarge),
                subtitle: steps[i].turn == Turn.arrive
                    ? null
                    : Text(fmtMetres(steps[i].metres)),
              ),
          ],
          const Divider(height: 32),
          Text(sources, style: t.bodySmall),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.sheet,
    shape: const CircleBorder(),
    elevation: 4,
    child: IconButton(
      tooltip: label,
      iconSize: 26,
      padding: const EdgeInsets.all(12),
      icon: Icon(icon, color: Palette.ink),
      onPressed: onPressed,
    ),
  );
}

IconData turnIcon(Turn t) => switch (t) {
  Turn.start => Icons.navigation,
  Turn.straight => Icons.straight,
  Turn.slightLeft => Icons.turn_slight_left,
  Turn.left => Icons.turn_left,
  Turn.sharpLeft => Icons.turn_sharp_left,
  Turn.slightRight => Icons.turn_slight_right,
  Turn.right => Icons.turn_right,
  Turn.sharpRight => Icons.turn_sharp_right,
  Turn.uTurn => Icons.u_turn_left,
  Turn.arrive => Icons.flag,
};
