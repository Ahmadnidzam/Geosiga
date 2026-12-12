import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/device_session.dart';
import '../../core/geosiga_api.dart';
import '../../core/map_assets.dart';
import '../../core/theme.dart';
import '../assistant/offline_model.dart';
import '../consent/consent_page.dart';
import 'intro_info.dart';

/// Opening flow (UI-02), in order: load data while there is signal (status,
/// news, education, offline map); on first open, the privacy consent
/// (MB-12) and a briefing that asks each phone permission; then the offline
/// AI download, on Wi-Fi or mobile data. Failures never block: each step
/// says honestly whether it used fresh data, a stored copy, or nothing.
class IntroPage extends StatefulWidget {
  const IntroPage({
    super.key,
    required this.api,
    required this.session,
    required this.onConsented,
    required this.onDone,
  });

  final GeosigaApi api;
  final DeviceSession session;

  /// Consent was given inside the intro; the root rebuilds with the new session.
  final VoidCallback onConsented;
  final VoidCallback onDone;

  /// Hero art; until the file exists the screen shows the brand gradient.
  static const heroAsset = 'assets/brand/intro-hero.jpg';

  @override
  State<IntroPage> createState() => _IntroPageState();
}

enum _Stage { loading, consent, info, ai }

enum _Ai { off, unsupported, ready, pending, downloading, failed }

class _IntroPageState extends State<IntroPage> {
  static const _infoKey = 'intro_info_seen';

  final _steps = <String, String?>{
    'Status gunung api': null,
    'Berita resmi': null,
    'Materi edukasi': null,
    'Peta luring Magelang': null,
  };
  var _stage = _Stage.loading;
  _Ai? _ai;
  bool _metered = false;

  bool get _loaded => _steps.values.every((v) => v != null);

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    await Future.wait([
      _fetch('Status gunung api', 'status'),
      _fetch('Berita resmi', 'news'),
      _fetch('Materi edukasi', 'education'),
      _map(),
      _checkAi(),
    ]);
    if (_stage == _Stage.loading) _next();
  }

  Future<void> _fetch(String step, String path) async {
    String result;
    try {
      final p = await widget.api.load(path);
      result = p.notCurrent ? 'salinan tersimpan, bukan data terkini' : 'siap';
    } on Exception {
      result = 'tidak tersedia, coba lagi saat ada sinyal';
    }
    if (mounted) setState(() => _steps[step] = result);
  }

  Future<void> _map() async {
    String result;
    try {
      await MapAssets.load();
      result = 'siap';
    } on Object {
      result = 'gagal dimuat';
    }
    if (mounted) setState(() => _steps['Peta luring Magelang'] = result);
  }

  Future<void> _checkAi() async {
    final m = OfflineModel.instance;
    final _Ai state;
    if (!OfflineModel.enabled) {
      state = _Ai.off;
    } else if (!await m.supported) {
      state = _Ai.unsupported;
    } else if (await m.downloaded) {
      state = _Ai.ready;
    } else {
      state = m.progress.value != null ? _Ai.downloading : _Ai.pending;
      _metered = !await OfflineModel.unmetered;
    }
    if (mounted) setState(() => _ai = state);
  }

  /// Moves to the next stage; called when loading ends or is skipped.
  Future<void> _next() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final next = switch (_stage) {
      _Stage.loading when widget.session.choice == null => _Stage.consent,
      _Stage.loading ||
      _Stage.consent when prefs.getBool(_infoKey) != true => _Stage.info,
      _ => _Stage.ai,
    };
    if (_stage == _Stage.info) await prefs.setBool(_infoKey, true);
    if (!mounted) return;
    if (next != _Stage.ai) {
      setState(() => _stage = next);
      return;
    }
    // Offline AI is the last thing prepared: it starts by itself on Wi-Fi or
    // mobile data (the size is shown); the user may continue meanwhile.
    if (_ai == _Ai.pending || _ai == _Ai.failed) {
      setState(() {
        _stage = _Stage.ai;
        _ai = _Ai.downloading;
      });
      try {
        await OfflineModel.instance.download();
        if (mounted) setState(() => _ai = _Ai.ready);
      } on Exception {
        if (mounted) setState(() => _ai = _Ai.failed);
      }
      return;
    }
    if (_ai == _Ai.downloading) {
      setState(() => _stage = _Stage.ai);
      return;
    }
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_stage == _Stage.consent) {
      return ConsentPage(
        api: widget.api,
        session: widget.session,
        onDone: () {
          widget.onConsented();
          _next();
        },
      );
    }
    return Scaffold(
      backgroundColor: Palette.brand,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            IntroPage.heroAsset,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Palette.paper, Palette.brandWash, Palette.brand],
                ),
              ),
            ),
          ),
          SafeArea(
            // Scrolls only when large text makes the panel taller than the screen.
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Image.asset(
                              'assets/brand/logo-geosiga.png',
                              width: 96,
                              height: 96,
                              excludeFromSemantics: true,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Semantics(
                            header: true,
                            child: Text(
                              'GeoSiga',
                              style: t.headlineMedium?.copyWith(
                                color: Palette.brandDark,
                                fontSize: 40,
                              ),
                            ),
                          ),
                          Text(
                            'Siap · Pahami · Selamat',
                            style: t.titleMedium?.copyWith(
                              color: Palette.brandDark,
                            ),
                          ),
                          const Spacer(),
                          _Panel(
                            children: _stage == _Stage.info
                                ? [
                                    IntroInfo(
                                      locationConsented:
                                          widget.session.choice == 'granted',
                                      onContinue: _next,
                                    ),
                                  ]
                                : _progress(t),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _progress(TextTheme t) => [
    Text(
      'Menyiapkan data agar tetap bisa dipakai tanpa sinyal',
      style: t.titleMedium,
    ),
    const SizedBox(height: 8),
    for (final e in _steps.entries) _StepRow(label: e.key, result: e.value),
    _StepRow(label: 'AI luring', result: _aiText),
    // Slow or no signal must never keep someone from the app.
    if (_stage == _Stage.loading && !_loaded)
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(onPressed: _next, child: const Text('Lewati')),
      ),
    if (_ai == _Ai.downloading) ...[
      const SizedBox(height: 6),
      ValueListenableBuilder(
        valueListenable: OfflineModel.instance.progress,
        builder: (_, p, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(value: p),
            const SizedBox(height: 4),
            Text(
              '${((p ?? 0) * 100).toStringAsFixed(0)}% dari 1,2 GB'
              '${_metered ? ' · memakai data seluler' : ''}',
              style: t.bodySmall,
            ),
          ],
        ),
      ),
    ],
    if (_stage == _Stage.ai && _ai == _Ai.downloading)
      Align(
        alignment: Alignment.centerRight,
        // The download keeps running; progress shows under Offline.
        child: TextButton(
          onPressed: widget.onDone,
          child: const Text('Lanjut, unduh di latar'),
        ),
      ),
    if (_stage == _Stage.ai && _ai != _Ai.downloading)
      FilledButton(onPressed: widget.onDone, child: const Text('Masuk')),
  ];

  String? get _aiText => switch (_ai) {
    null => null,
    _Ai.off => 'tidak dipasang di build pengembangan',
    _Ai.unsupported => 'tidak dipakai di HP ini (memori < 6 GB)',
    _Ai.ready => 'siap',
    _Ai.pending => 'diunduh setelah langkah awal (1,2 GB)',
    _Ai.downloading => 'mengunduh...',
    _Ai.failed => 'unduhan gagal; coba lagi dari menu Offline',
  };
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Palette.sheet.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    ),
  );
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.label, required this.result});

  final String label;
  final String? result;

  @override
  Widget build(BuildContext context) {
    final done = result != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: done
                  ? Icon(
                      result == 'siap' ? Icons.check_circle : Icons.info,
                      color: result == 'siap' ? Palette.brand : Palette.inkSoft,
                      size: 22,
                    )
                  : const CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                done ? '$label: $result' : '$label...',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
