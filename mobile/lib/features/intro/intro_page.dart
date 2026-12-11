import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/geosiga_api.dart';
import '../../core/map_assets.dart';
import '../../core/theme.dart';
import '../assistant/offline_model.dart';

/// Opening screen (UI-02): loads data while there is signal so later screens
/// work offline (status, news, education, offline map), and on first open
/// offers the offline AI download. Failures never block: each step says
/// honestly whether it used fresh data, a stored copy, or nothing.
class IntroPage extends StatefulWidget {
  const IntroPage({super.key, required this.api, required this.onDone});

  final GeosigaApi api;
  final VoidCallback onDone;

  /// Hero art; until the file exists the screen shows the brand gradient.
  static const heroAsset = 'assets/brand/intro-hero.jpg';

  @override
  State<IntroPage> createState() => _IntroPageState();
}

enum _Ai { off, unsupported, ready, ask, downloading, later }

class _IntroPageState extends State<IntroPage> {
  static const _askedKey = 'intro_ai_asked';

  final _steps = <String, String?>{
    'Status gunung api': null,
    'Berita resmi': null,
    'Materi edukasi': null,
    'Peta luring Magelang': null,
  };
  _Ai? _ai;

  bool get _loaded => _steps.values.every((v) => v != null);
  bool get _waiting => _ai == _Ai.ask || _ai == _Ai.downloading;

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
    _finishIfReady();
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
    } else if (m.progress.value != null) {
      state = _Ai.downloading;
    } else {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getBool(_askedKey) == true ? _Ai.later : _Ai.ask;
    }
    if (mounted) setState(() => _ai = state);
  }

  Future<void> _answerAi(bool download) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askedKey, true);
    if (!download) {
      setState(() => _ai = _Ai.later);
      _finishIfReady();
      return;
    }
    setState(() => _ai = _Ai.downloading);
    try {
      await OfflineModel.instance.download();
      if (mounted) setState(() => _ai = _Ai.ready);
    } on Exception {
      if (mounted) setState(() => _ai = _Ai.later);
    }
    _finishIfReady();
  }

  void _finishIfReady() {
    if (mounted && _loaded && _ai != null && !_waiting) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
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
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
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
                          children: [
                            Text(
                              'Menyiapkan data agar tetap bisa dipakai tanpa sinyal',
                              style: t.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            for (final e in _steps.entries)
                              _StepRow(label: e.key, result: e.value),
                            _StepRow(label: 'AI luring', result: _aiText),
                            // Slow or no signal must never keep someone from the app.
                            if (!_loaded)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: widget.onDone,
                                  child: const Text('Lewati'),
                                ),
                              ),
                            if (_ai == _Ai.downloading)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: ValueListenableBuilder(
                                  valueListenable:
                                      OfflineModel.instance.progress,
                                  builder: (_, p, _) =>
                                      LinearProgressIndicator(value: p),
                                ),
                              ),
                            if (_ai == _Ai.ask) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Unduh AI luring (1,2 GB) agar asisten memahami pertanyaan saat tanpa sinyal? Gunakan Wi-Fi. Bisa juga nanti dari menu Offline.',
                                style: t.bodyMedium,
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _answerAi(false),
                                      child: const Text('Nanti'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: () => _answerAi(true),
                                      child: const Text('Unduh'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (_ai == _Ai.downloading)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  // The download keeps running; progress shows under Offline.
                                  onPressed: widget.onDone,
                                  child: const Text('Lanjut, unduh di latar'),
                                ),
                              ),
                          ],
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
    );
  }

  String? get _aiText => switch (_ai) {
    null => null,
    _Ai.off => 'tidak dipasang di build pengembangan',
    _Ai.unsupported => 'tidak dipakai di HP ini (memori < 6 GB)',
    _Ai.ready => 'siap',
    _Ai.ask => 'belum diunduh',
    _Ai.downloading => 'mengunduh...',
    _Ai.later => 'belum diunduh (bisa dari menu Offline)',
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
