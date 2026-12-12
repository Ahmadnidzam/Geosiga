import 'dart:async';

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
/// (MB-12) and a briefing that asks each phone permission. The offline AI then
/// downloads in the background; its progress is in settings (UI-06). Failures never block: each step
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

enum _Stage { loading, consent, info }

class _IntroPageState extends State<IntroPage> {
  static const _infoKey = 'intro_info_seen';

  final _steps = <String, String?>{
    'Status gunung api': null,
    'Berita resmi': null,
    'Materi edukasi': null,
    'Peta offline Magelang': null,
  };
  var _stage = _Stage.loading;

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
    if (mounted) setState(() => _steps['Peta offline Magelang'] = result);
  }

  /// Moves to the next stage; called when loading ends or is skipped.
  Future<void> _next() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final next = switch (_stage) {
      _Stage.loading when widget.session.choice == null => _Stage.consent,
      _Stage.loading ||
      _Stage.consent when prefs.getBool(_infoKey) != true => _Stage.info,
      _ => null,
    };
    if (_stage == _Stage.info) await prefs.setBool(_infoKey, true);
    if (!mounted) return;
    if (next != null) {
      setState(() => _stage = next);
      return;
    }
    unawaited(OfflineModel.instance.autoDownload());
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
    // Slow or no signal must never keep someone from the app.
    if (_stage == _Stage.loading && !_loaded)
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(onPressed: _next, child: const Text('Lewati')),
      ),
  ];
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
