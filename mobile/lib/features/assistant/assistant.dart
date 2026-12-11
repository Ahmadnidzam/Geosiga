import '../../core/evac_package.dart';
import '../../core/format.dart';

enum AskIntent { todo, where, status, contacts, helpMessage, prepare, unknown }

/// One answer. Text only quotes stored data (draft §8): no step, status,
/// place or route is ever written that is not in the stored package or alert.
class Answer {
  const Answer(
    this.text,
    this.source, {
    this.openRoute = false,
    this.label = 'ASISTEN LURING (ATURAN)',
  });

  final String text;
  final String source;

  /// Who answered, shown above the answer.
  final String label;

  /// The answer is "go to the action screen": the route is drawn there.
  final bool openRoute;
}

/// Offline assistant without a model (MB-06 fallback, also used on phones
/// without enough memory). Picks an intent from the question, then quotes.
class RuleAssistant {
  RuleAssistant(
    this.package,
    this.alerts, {
    required this.alertsCurrent,
    required this.alertsSavedAt,
  });

  final EvacPackage package;

  /// Alerts concerning the user, newest first, from the last stored copy.
  final List<Map<String, dynamic>> alerts;
  final bool alertsCurrent;
  final DateTime? alertsSavedAt;

  static const _keywords = {
    AskIntent.where: [
      'ke mana',
      'kemana',
      'pergi',
      'titik kumpul',
      'rute',
      'jalan',
      'mengungsi',
      'evakuasi',
      'lari',
    ],
    AskIntent.status: [
      'status',
      'level',
      'tingkat',
      'kapan',
      'terakhir',
      'diperbarui',
    ],
    AskIntent.contacts: [
      'kontak',
      'telepon',
      'nomor',
      'hubungi',
      'bpbd',
      'darurat',
    ],
    AskIntent.helpMessage: [
      'minta bantuan',
      'tolong',
      'sms',
      'pesan',
      'terjebak',
      'luka',
    ],
    AskIntent.prepare: [
      'bersiap',
      'persiapan',
      'siapkan',
      'tas siaga',
      'sebelum',
    ],
    AskIntent.todo: [
      'lakukan',
      'harus',
      'langkah',
      'apa yang',
      'bagaimana',
      'sekarang',
    ],
  };

  /// First matching intent in the order above (specific before general).
  static AskIntent classify(String question) {
    final q = question.toLowerCase();
    for (final e in _keywords.entries) {
      // match at a word start, so 'siapa' does not hit 'siap...'
      if (e.value.any((k) => RegExp('(^|[^a-z])$k').hasMatch(q))) return e.key;
    }
    return AskIntent.unknown;
  }

  Map<String, dynamic>? get _top => alerts.isEmpty ? null : alerts.first;

  String get _freshness => alertsCurrent
      ? 'data terkini'
      : 'BUKAN data terkini, tersimpan ${fmtTime(alertsSavedAt?.toIso8601String())}; status bisa sudah berubah';

  static const _official = 'Bila ragu, ikuti arahan petugas atau telepon 112.';

  Answer answer(AskIntent intent, {double? lat, double? lng}) {
    switch (intent) {
      case AskIntent.todo:
        final a = _top;
        final g = a == null ? null : package.guidanceFor(a);
        if (g == null) {
          return _none(
            'Belum ada peringatan untuk wilayah Anda yang langkahnya tersimpan.',
          );
        }
        final steps = ((g['steps'] as List?) ?? []).cast<String>();
        return Answer(
          '${a!['title']}:\n${[for (var i = 0; i < steps.length; i++) '${i + 1}. ${steps[i]}'].join('\n')}',
          '${g['label'] ?? ''} Sumber: ${g['source'] ?? '-'}',
        );
      case AskIntent.where:
        final points = package.assemblyPoints;
        if (points.isEmpty) return _none('Belum ada titik kumpul tersimpan.');
        return Answer(
          'Titik kumpul tersimpan:\n${points.map((p) => '• ${p['name']}${p['description'] == null ? '' : ' (${p['description']})'}').join('\n')}\n'
              'Rute dihitung di layar tindakan.',
          'Titik kumpul dari pemda, paket disimpan ${fmtTime(package.savedAt?.toIso8601String())}',
          openRoute: _top != null,
        );
      case AskIntent.status:
        if (alerts.isEmpty) {
          return _none(
            'Tidak ada peringatan tersimpan untuk wilayah Anda ($_freshness).',
          );
        }
        return Answer(
          alerts
              .take(3)
              .map(
                (a) =>
                    '• ${a['title']}${a['official_level'] == null ? '' : ': ${a['official_level']}'}, terbit ${fmtTime(a['published_at'])}',
              )
              .join('\n'),
          'Sumber: MAGMA Indonesia, PVMBG / BMKG; $_freshness. GEOSIGA bukan kanal peringatan resmi.',
        );
      case AskIntent.contacts:
        final guides = package.localGuides
            .where(
              (g) => '${g['title']} ${g['body']}'.toLowerCase().contains(
                RegExp('kontak|telepon|telp|hp|wa'),
              ),
            )
            .map((g) => '• ${g['title']}: ${g['body']}');
        return Answer(
          ['• Darurat: 112', ...guides].join('\n'),
          guides.isEmpty
              ? 'Pemda belum menyimpan kontak setempat.'
              : 'Panduan pemda setempat',
        );
      case AskIntent.helpMessage:
        final where = lat == null
            ? '[tulis lokasi Anda]'
            : 'https://www.openstreetmap.org/?mlat=${lat.toStringAsFixed(5)}&mlon=${lng!.toStringAsFixed(5)}';
        return Answer(
          'Tolong, saya butuh bantuan. Lokasi: $where. Jumlah orang: [isi]. Kondisi: [isi].',
          'Templat pesan; salin lalu kirim lewat SMS atau WhatsApp ke keluarga atau petugas. Tidak dikirim otomatis.',
        );
      case AskIntent.prepare:
        final kind = _top?['kind'] ?? 'volcano';
        final t = package.templates
            .where((t) => t['kind'] == kind && t['tier'] == 1)
            .firstOrNull;
        if (t == null) return _none('Panduan persiapan belum tersimpan.');
        final steps = ((t['steps'] as List?) ?? []).cast<String>();
        return Answer(
          steps.map((s) => '• $s').join('\n'),
          '${t['is_example'] == true ? 'CONTOH templat, belum disahkan.' : 'Templat arahan.'} Sumber: ${t['source'] ?? '-'}',
        );
      case AskIntent.unknown:
        return _none(
          'Jawaban untuk pertanyaan itu tidak ada di data tersimpan.',
        );
    }
  }

  Answer _none(String why) => Answer(
    '$why $_official',
    'Asisten luring hanya menjawab dari data tersimpan.',
  );
}
