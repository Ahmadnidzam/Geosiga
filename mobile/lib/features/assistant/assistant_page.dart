import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../core/device_session.dart';
import '../../core/evac_package.dart';
import '../../core/geosiga_api.dart';
import '../../core/location.dart';
import '../../core/open_link.dart';
import '../../core/theme.dart';
import '../action/action_page.dart';
import '../drill/drill_page.dart';
import 'assistant.dart';
import 'offline_model.dart';

/// Assistant (MB-06). Works offline: answers only from data on the phone.
class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key, required this.api, required this.session});

  final GeosigaApi api;
  final DeviceSession session;

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final _tts = FlutterTts();
  final _input = TextEditingController();
  final _chat = <(String, Answer?)>[]; // question, answer
  RuleAssistant? _brain;
  bool? _modelSupported;
  bool _modelReady = false;
  double? _downloading;
  bool _thinking = false;

  static const _buttons = [
    ('Apa yang harus saya lakukan sekarang?', AskIntent.todo),
    ('Ke mana saya harus pergi?', AskIntent.where),
    ('Apa status terakhir dan kapan diperbarui?', AskIntent.status),
    ('Kontak darurat', AskIntent.contacts),
    ('Tulis pesan minta bantuan', AskIntent.helpMessage),
    ('Bagaimana cara bersiap?', AskIntent.prepare),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tts.stop();
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final m = OfflineModel.instance;
    final supported = await m.supported;
    final ready = supported && await m.downloaded;
    if (mounted) {
      setState(() {
        _modelSupported = supported;
        _modelReady = ready;
      });
    }
    final package = await EvacPackage.load();
    final q = widget.session.alertsQuery;
    var alerts = <Map<String, dynamic>>[];
    Payload? p;
    try {
      p = await widget.api.load(q == null ? 'alerts' : 'alerts?$q');
      alerts = ((p.body['alerts'] as List?) ?? [])
          .cast<Map<String, dynamic>>()
          .where((a) => a['for_you'] == true)
          .toList();
    } on Exception {
      // Nothing stored yet: the assistant says so.
    }
    if (!mounted) return;
    setState(
      () => _brain = RuleAssistant(
        package,
        alerts,
        alertsCurrent: p != null && !p.notCurrent,
        alertsSavedAt: p?.savedAt,
      ),
    );
  }

  /// Free questions go to the online assistant first (BE-14, MB-13); it answers
  /// only from official data on the server. Null = offline or not answerable.
  Future<Answer?> _askOnline(String question) async {
    try {
      final r = await widget.api.send(
        'POST',
        'assistant/ask',
        body: {
          'question': question.trim(),
          if (widget.session.regionSlug != null)
            'region': widget.session.regionSlug,
        },
      );
      if (r['mode'] != 'ai') return null;
      final meta = (r['meta'] as Map<String, dynamic>?) ?? {};
      final sources = ((r['sources'] as List?) ?? []).join('; ');
      return Answer(
        '${r['answer']}',
        [
          if (sources.isNotEmpty) 'Sumber: $sources',
          '${meta['label'] ?? ''}',
          '${meta['disclaimer'] ?? 'GEOSIGA bukan kanal peringatan resmi.'}',
        ].where((s) => s.isNotEmpty).join(' · '),
        label: 'AI DARING',
      );
    } on Exception {
      return null;
    }
  }

  Future<void> _ask(String question, [AskIntent? intent]) async {
    final brain = _brain;
    if (brain == null || question.trim().isEmpty || _thinking) return;
    if (intent == null) {
      setState(() => _thinking = true);
      final online = await _askOnline(question);
      if (!mounted) return;
      setState(() => _thinking = false);
      if (online != null) {
        setState(() => _chat.add((question.trim(), online)));
        _input.clear();
        return;
      }
    }
    // Offline (keputusan "Peran AI"): every typed question goes to the offline
    // AI first; it only picks what is asked, the answer comes from stored data.
    // Rules are the fallback when the model is absent or unsure.
    AskIntent? picked;
    if (intent == null && _modelReady) {
      setState(() => _thinking = true);
      picked = await OfflineModel.instance.classify(question);
      if (!mounted) return;
      setState(() => _thinking = false);
    }
    final byModel = picked != null && picked != AskIntent.unknown;
    final i = intent ?? (byModel ? picked : RuleAssistant.classify(question));
    final pos = i == AskIntent.helpMessage ? await currentPosition() : null;
    var a = brain.answer(i, lat: pos?.latitude, lng: pos?.longitude);
    if (byModel) {
      a = Answer(
        a.text,
        '${a.source} · Jenis pertanyaan dipilih AI luring (Qwen3.5-2B); isi jawaban dari data tersimpan.',
        openRoute: a.openRoute,
        label: 'ASISTEN LURING (AI LURING + ATURAN)',
      );
    }
    if (!mounted) return;
    setState(() => _chat.add((question.trim(), a)));
    _input.clear();
  }

  Future<void> _download() async {
    setState(() => _downloading = 0);
    try {
      await OfflineModel.instance.download((p) {
        if (mounted) setState(() => _downloading = p);
      });
      if (mounted) setState(() => _modelReady = true);
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unduhan gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  Widget _modelCard(TextTheme t) {
    final String text;
    Widget? action;
    if (_modelSupported != true) {
      text =
          'AI luring tidak dipakai di HP ini (memori kurang dari 6 GB). Asisten tetap menjawab dari data tersimpan.';
    } else if (_downloading != null) {
      text =
          'Mengunduh model AI luring... ${(_downloading! * 100).toStringAsFixed(0)}%';
      action = LinearProgressIndicator(value: _downloading);
    } else if (_modelReady) {
      text =
          'AI luring siap (Qwen3.5-2B, Apache-2.0). AI hanya memahami pertanyaan; jawaban tetap dari data tersimpan.';
      action = TextButton(
        onPressed: () async {
          await OfflineModel.instance.delete();
          if (mounted) setState(() => _modelReady = false);
        },
        child: const Text('Hapus model (bebaskan 1,2 GB)'),
      );
    } else {
      text =
          'Opsional: unduh AI luring (1,2 GB) agar pertanyaan bebas lebih dipahami saat tanpa sinyal. Gunakan Wi-Fi.';
      action = OutlinedButton.icon(
        onPressed: _download,
        icon: const Icon(Icons.download),
        label: const Text('Unduh lewat Wi-Fi'),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(text, style: t.bodyMedium),
            if (action != null) ...[const SizedBox(height: 8), action],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asisten'),
        actions: [
          IconButton(
            tooltip: 'Latihan (simulasi)',
            icon: const Icon(Icons.school_outlined),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const DrillPage())),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Saat online, pertanyaan yang Anda ketik dijawab AI daring dari data resmi di server GEOSIGA (tanpa lokasi atau data pribadi Anda). '
                  'Tombol pertanyaan dan mode tanpa sinyal menjawab dari data di HP Anda. Bukan kanal peringatan resmi.',
                  style: t.bodyMedium,
                ),
                const SizedBox(height: 8),
                _modelCard(t),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, intent) in _buttons)
                      ActionChip(
                        label: Text(label),
                        onPressed: _brain == null
                            ? null
                            : () => _ask(label, intent),
                      ),
                  ],
                ),
                for (final (q, a) in _chat) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Palette.basalt,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        q,
                        style: t.bodyLarge?.copyWith(color: Palette.paper),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Semantics(
                        liveRegion: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a!.label,
                              style: t.labelSmall?.copyWith(letterSpacing: 1.2),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              a.text,
                              style: t.bodyLarge?.copyWith(fontSize: 18),
                            ),
                            const SizedBox(height: 6),
                            Text(a.source, style: t.bodySmall),
                            Wrap(
                              spacing: 4,
                              children: [
                                TextButton.icon(
                                  onPressed: () async {
                                    await _tts.setLanguage('id-ID');
                                    await _tts.speak(a.text);
                                  },
                                  icon: const Icon(Icons.volume_up),
                                  label: const Text('Bacakan'),
                                ),
                                TextButton.icon(
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: a.text),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Disalin')),
                                    );
                                  },
                                  icon: const Icon(Icons.copy),
                                  label: const Text('Salin'),
                                ),
                                if (a.openRoute && _brain!.alerts.isNotEmpty)
                                  TextButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => ActionPage(
                                          alert: _brain!.alerts.first,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.map),
                                    label: const Text('Lihat rute'),
                                  ),
                                if (a.text.contains('112'))
                                  TextButton.icon(
                                    onPressed: () =>
                                        openLink(context, 'tel:112'),
                                    icon: const Icon(Icons.call),
                                    label: const Text('Telepon 112'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_thinking) const LinearProgressIndicator(),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      decoration: const InputDecoration(
                        labelText: 'Tulis pertanyaan',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kirim',
                    icon: const Icon(Icons.send),
                    onPressed: () => _ask(_input.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
