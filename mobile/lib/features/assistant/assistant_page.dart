import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/a11y.dart';
import '../../core/device_session.dart';
import '../../core/evac_package.dart';
import '../../core/geosiga_api.dart';
import '../../core/location.dart';
import '../../core/open_link.dart';
import '../../core/theme.dart';
import '../action/action_page.dart';
import 'assistant.dart';
import 'offline_model.dart';
import 'offline_model_card.dart';

/// Assistant chat (MB-06), shown in the floating bubble on the main tabs
/// (UI-04). Works offline: answers only from data on the phone.
class AssistantPanel extends StatefulWidget {
  const AssistantPanel({
    super.key,
    required this.api,
    required this.session,
    required this.onClose,
  });

  final GeosigaApi api;
  final DeviceSession session;
  final VoidCallback onClose;

  @override
  State<AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends State<AssistantPanel> {
  final _tts = FlutterTts();
  final _speech = SpeechToText();
  bool _listening = false;
  final _input = TextEditingController();
  final _scroll = ScrollController();

  /// Question and answer; a null answer is still being worked on.
  final _chat = <(String, Answer?)>[];
  RuleAssistant? _brain;
  late final Future<RuleAssistant> _ready = _load();
  bool _thinking = false;

  /// What the assistant is doing right now, shown in the pending bubble.
  String _step = '';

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
    _ready;
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<RuleAssistant> _load() async {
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
    final brain = RuleAssistant(
      package,
      alerts,
      alertsCurrent: p != null && !p.notCurrent,
      alertsSavedAt: p?.savedAt,
    );
    if (mounted) setState(() => _brain = brain);
    return brain;
  }

  /// Free questions go to the online assistant first (BE-14, MB-13); it answers
  /// only from official data on the server. Null = offline or not answerable.
  Future<Answer?> _askOnline(String question) async {
    try {
      final r = await widget.api.send(
        'POST',
        'assistant/ask',
        body: {'question': question},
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

  void _setStep(String step) {
    if (mounted) setState(() => _step = step);
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  });

  /// The question shows at once; the pending bubble names each step until
  /// the answer replaces it.
  Future<void> _ask(String question, [AskIntent? intent]) async {
    final q = question.trim();
    if (q.isEmpty || _thinking) return;
    _input.clear();
    setState(() {
      _thinking = true;
      _chat.add((q, null));
      _step = _brain == null
          ? 'Memuat data di HP…'
          : intent == null
          ? 'Menghubungi AI daring…'
          : 'Menyusun jawaban dari data di HP…';
    });
    _scrollDown();
    final brain = await _ready;
    if (intent == null) _setStep('Menghubungi AI daring…');
    final a = await _answer(brain, q, intent);
    if (!mounted) return;
    setState(() {
      _chat[_chat.length - 1] = (q, a);
      _thinking = false;
    });
    _scrollDown();
    if (A11y.readAssistant.value) {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(A11y.speechRate.value);
      await _tts.speak(a.text);
    }
  }

  Future<Answer> _answer(
    RuleAssistant brain,
    String question,
    AskIntent? intent,
  ) async {
    if (intent == null) {
      final online = await _askOnline(question);
      if (online != null) return online;
    }
    // Offline (keputusan "Peran AI"): every typed question goes to the offline
    // AI first; it only picks what is asked, the answer comes from stored data.
    // Rules are the fallback when the model is absent or unsure.
    AskIntent? picked;
    if (intent == null && OfflineModel.enabled) {
      _setStep('Tidak terhubung. AI luring di HP sedang memahami pertanyaan…');
      picked = await OfflineModel.instance.classify(question);
    }
    final byModel = picked != null && picked != AskIntent.unknown;
    final i = intent ?? (byModel ? picked : RuleAssistant.classify(question));
    if (i == AskIntent.helpMessage) _setStep('Mengambil lokasi Anda…');
    final pos = i == AskIntent.helpMessage ? await currentPosition() : null;
    _setStep('Menyusun jawaban dari data tersimpan…');
    final a = brain.answer(i, lat: pos?.latitude, lng: pos?.longitude);
    if (!byModel) return a;
    return Answer(
      a.text,
      '${a.source} · Jenis pertanyaan dipilih AI luring (Qwen3.5-2B); isi jawaban dari data tersimpan.',
      openRoute: a.openRoute,
      label: 'ASISTEN LURING (AI LURING + ATURAN)',
    );
  }

  /// Microphone: the phone's own speech recognizer writes the question in
  /// the text field, then it is sent like a typed one. GEOSIGA never
  /// receives audio.
  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final ready = await _speech.initialize(
      onStatus: (s) {
        if (mounted) setState(() => _listening = s == 'listening');
      },
      onError: (e) {
        if (!mounted) return;
        setState(() => _listening = false);
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Suara tidak tertangkap. Coba lagi atau ketik pertanyaan.',
            ),
          ),
        );
      },
    );
    if (!ready) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Pengenalan suara tidak tersedia atau izin mikrofon ditolak. Ketik pertanyaan Anda.',
          ),
        ),
      );
      return;
    }
    await _speech.listen(
      onResult: (r) {
        _input.text = r.recognizedWords;
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
          _ask(r.recognizedWords);
        }
      },
      listenOptions: SpeechListenOptions(
        localeId: 'id_ID',
        cancelOnError: true,
        listenMode: ListenMode.dictation,
      ),
    );
  }

  void _close() {
    _tts.stop();
    _speech.stop();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      elevation: 12,
      color: Palette.paper,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: Palette.brand,
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
            child: Row(
              children: [
                const Icon(Icons.smart_toy_outlined, color: Palette.onBrand),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Asisten AI',
                    style: t.titleMedium?.copyWith(color: Palette.onBrand),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup asisten',
                  color: Palette.onBrand,
                  icon: const Icon(Icons.close),
                  onPressed: _close,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Online: dijawab AI daring dari data resmi. Tanpa sinyal: dijawab dari data di HP. '
                  'Bukan kanal peringatan resmi.',
                  style: t.bodySmall,
                ),
                // Development builds have no offline model; the card would only say so.
                if (OfflineModel.enabled) ...[
                  const SizedBox(height: 8),
                  const OfflineModelCard(),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (label, intent) in _buttons)
                      ActionChip(
                        label: Text(label),
                        onPressed: _thinking ? null : () => _ask(label, intent),
                      ),
                  ],
                ),
                for (final (q, a) in _chat) ...[
                  const SizedBox(height: 16),
                  _Question(q),
                  const SizedBox(height: 8),
                  _AiRow(
                    child: a == null ? _pending(t) : _answerBody(context, a),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: _listening ? 'Berhenti mendengarkan' : 'Bicara',
                  iconSize: 28,
                  color: _listening ? Palette.danger : Palette.brandDark,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    backgroundColor: Palette.brandWash,
                  ),
                  icon: Icon(_listening ? Icons.stop : Icons.mic),
                  onPressed: _toggleMic,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _ask,
                    decoration: const InputDecoration(
                      labelText: 'Ketik pertanyaan',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(28)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Kirim',
                  iconSize: 26,
                  style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
                  icon: const Icon(Icons.send),
                  onPressed: _thinking ? null : () => _ask(_input.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pending(TextTheme t) => Semantics(
    liveRegion: true,
    child: Row(
      children: [
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Berpikir · $_step',
            style: t.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
          ),
        ),
      ],
    ),
  );

  Widget _answerBody(BuildContext context, Answer a) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.label, style: t.labelSmall?.copyWith(letterSpacing: 1.2)),
          const SizedBox(height: 4),
          SelectableText(a.text, style: t.bodyLarge?.copyWith(fontSize: 18)),
          const SizedBox(height: 6),
          Text(a.source, style: t.bodySmall),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: () async {
                  await _tts.setLanguage('id-ID');
                  await _tts.setSpeechRate(A11y.speechRate.value);
                  await _tts.speak(a.text);
                },
                icon: const Icon(Icons.volume_up),
                label: const Text('Bacakan'),
              ),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: a.text));
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Disalin')));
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
                        notCurrent: !_brain!.alertsCurrent,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.map),
                  label: const Text('Lihat rute'),
                ),
              if (a.text.contains('112'))
                TextButton.icon(
                  onPressed: () => openLink(context, 'tel:112'),
                  icon: const Icon(Icons.call),
                  label: const Text('Telepon 112'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Container(
      margin: const EdgeInsets.only(left: 48),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: Palette.brand,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(4),
        ),
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: Palette.onBrand),
      ),
    ),
  );
}

/// Assistant side of the chat: logo and a card bubble.
class _AiRow extends StatelessWidget {
  const _AiRow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipOval(
        child: Image.asset(
          'assets/brand/logo-geosiga.png',
          width: 36,
          height: 36,
          excludeFromSemantics: true,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Card(
          margin: EdgeInsets.zero,
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: Palette.rule),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(18),
            ),
          ),
          child: Padding(padding: const EdgeInsets.all(12), child: child),
        ),
      ),
    ],
  );
}
