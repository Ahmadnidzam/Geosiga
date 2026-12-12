import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/evac_package.dart';
import 'package:geosiga/features/assistant/assistant.dart';
import 'package:geosiga/features/assistant/offline_model.dart';

void main() {
  final package = EvacPackage(
    {
      'assembly_points': [
        {'name': 'Lapangan Desa A', 'description': null},
      ],
      'local_guides': [
        {'title': 'Kontak BPBD', 'body': 'Telepon 0293-000'},
      ],
    },
    [
      {
        'kind': 'volcano',
        'tier': 1,
        'steps': ['Siapkan tas siaga.'],
        'source': 'BNPB',
        'is_example': true,
      },
      {
        'kind': 'volcano',
        'tier': 2,
        'steps': ['Menuju titik kumpul.'],
        'source': 'BNPB',
        'is_example': true,
      },
    ],
    {},
    DateTime(2026),
  );
  final alert = {
    'id': 1,
    'kind': 'volcano',
    'tier': 2,
    'title': 'Merapi',
    'official_level': 'Level III (Siaga)',
    'published_at': '2026-01-01T00:00:00Z',
  };

  test('classifies common questions', () {
    expect(RuleAssistant.classify('Saya harus ke mana?'), AskIntent.where);
    expect(RuleAssistant.classify('Status merapi sekarang?'), AskIntent.status);
    expect(
      RuleAssistant.classify('Apa yang harus saya lakukan'),
      AskIntent.todo,
    );
    expect(RuleAssistant.classify('Nomor BPBD'), AskIntent.contacts);
    expect(RuleAssistant.classify('Siapa presiden?'), AskIntent.unknown);
  });

  test('quotes only stored steps, status and points', () {
    final b = RuleAssistant(
      package,
      [alert],
      alertsCurrent: true,
      alertsSavedAt: DateTime(2026),
    );
    expect(b.answer(AskIntent.todo).text, contains('1. Menuju titik kumpul.'));
    expect(b.answer(AskIntent.todo).source, contains('CONTOH'));
    expect(b.answer(AskIntent.where).text, contains('Lapangan Desa A'));
    expect(b.answer(AskIntent.status).text, contains('Level III (Siaga)'));
    expect(b.answer(AskIntent.contacts).text, contains('0293-000'));
    expect(b.answer(AskIntent.prepare).text, contains('Siapkan tas siaga.'));
  });

  test('stale status is labelled and unknown points to 112', () {
    final b = RuleAssistant(
      package,
      [alert],
      alertsCurrent: false,
      alertsSavedAt: DateTime(2026),
    );
    expect(b.answer(AskIntent.status).source, contains('BUKAN data terkini'));
    expect(
      b.answer(AskIntent.unknown).text,
      contains('tidak ada di data tersimpan'),
    );
    expect(b.answer(AskIntent.unknown).text, contains('112'));
  });

  test('no alert means no invented steps', () {
    final b = RuleAssistant(
      package,
      const [],
      alertsCurrent: true,
      alertsSavedAt: null,
    );
    expect(b.answer(AskIntent.todo).text, startsWith('Belum ada peringatan'));
  });

  test('model output maps only to known intents', () {
    expect(OfflineModel.parseIntent('where'), AskIntent.where);
    expect(
      OfflineModel.parseIntent('<think>\n</think>\n\nstatus.'),
      AskIntent.status,
    );
    expect(
      OfflineModel.parseIntent('<think>\n\n</think>\n\nLabel: prepare'),
      AskIntent.prepare,
    );
    expect(OfflineModel.parseIntent('Pergilah ke lapangan'), isNull);
  });
}
