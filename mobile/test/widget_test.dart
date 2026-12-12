import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/geosiga_api.dart';
import 'package:geosiga/features/settings/privacy_settings_page.dart';
import 'package:geosiga/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Synthetic server responses; no network.
const _meta = {
  'source': 'Sumber: MAGMA Indonesia, PVMBG',
  'disclaimer': 'GEOSIGA bukan kanal peringatan resmi PVMBG maupun BMKG.',
  'stale': false,
  'feeds': {},
};

http.Response _ok(Uri url) => http.Response(
  jsonEncode(
    url.path.endsWith('/status')
        ? {
            'volcanoes': [
              {
                'name': 'Contoh',
                'level': 3,
                'status': 'Level III (Siaga)',
                'valid_from': '2026-01-02T00:00:00.000000Z',
              },
              {
                'name': 'Lain',
                'level': 1,
                'status': 'Level I (Normal)',
                'valid_from': null,
              },
            ],
            'meta': _meta,
          }
        : {
            'templates': [],
            'regions': [],
            'alerts': [
              {
                'tier': 2,
                'title': 'Contoh: Level III (Siaga)',
                'official_level': 'Level III (Siaga)',
                'area': 'Contoh',
                'source': 'MAGMA',
                'published_at': '2026-01-02T00:00:00Z',
              },
            ],
            'meta': _meta,
          },
  ),
  200,
);

// A user who already consented.
const _consented = {
  'consent_choice': 'granted',
  'consent_policy': DeviceSession.policyVersion,
  'device_token': 't0k',
};

/// Tall screen so everything on the scrolling home page is built.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 9000);
  addTearDown(tester.view.reset);
}

Future<Widget> _app(GeosigaApi api) async =>
    GeosigaApp(session: await DeviceSession.load(), api: api);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(_consented));

  testWidgets('home shows source and disclaimer', (tester) async {
    _tall(tester);
    await tester.pumpWidget(
      await _app(
        GeosigaApi(
          client: MockClient((r) async => _ok(r.url)),
          baseUrl: 'http://x',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('bukan kanal peringatan resmi'), findsWidgets);
    expect(find.textContaining('Sumber: MAGMA Indonesia, PVMBG'), findsWidgets);
    expect(find.textContaining('TIDAK TERKINI'), findsNothing);
    // One source line for all tabs; the update time is behind the dot.
    expect(find.textContaining('Sumber: MAGMA Indonesia'), findsOneWidget);
    expect(find.textContaining('iperbarui'), findsNothing);
    await tester.tap(find.byTooltip('Status data: online'));
    await tester.pump();
    expect(find.textContaining('Online. Data terakhir masuk'), findsOneWidget);
  });

  testWidgets('offline falls back to stored copy labelled not current', (
    tester,
  ) async {
    _tall(tester);
    var online = true;
    var phoneOnline = false;
    final api = GeosigaApi(
      client: MockClient(
        (r) async =>
            online ? _ok(r.url) : throw http.ClientException('offline'),
      ),
      baseUrl: 'http://x',
      probe: () async => phoneOnline,
    );
    await api.load('status');
    await api.load('alerts');
    online = false;

    await tester.pumpWidget(await _app(api));
    await tester.pumpAndSettle();

    expect(find.textContaining('TIDAK TERKINI'), findsOneWidget);
    expect(find.text('Aman'), findsNothing);
    expect(find.byTooltip('Status data: offline'), findsOneWidget);
    // Internet is back but the server still fails: red, not grey.
    phoneOnline = true;
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(
      find.byTooltip('Status data: ada data yang belum masuk'),
      findsOneWidget,
    );
    await tester.tap(find.text('Waspada').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('TIDAK TERKINI'), findsOneWidget);
    expect(find.textContaining('Level III (Siaga)'), findsWidgets);
  });

  testWidgets('no data at all says unavailable', (tester) async {
    await tester.pumpWidget(
      await _app(
        GeosigaApi(
          client: MockClient((r) async => throw http.ClientException('x')),
          baseUrl: 'http://x',
          probe: () async => false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Data tidak tersedia'), findsOneWidget);
  });

  testWidgets('first open asks consent; agreeing registers the device', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    Map<String, dynamic>? sent;
    final api = GeosigaApi(
      client: MockClient((r) async {
        if (r.method == 'POST' && r.url.path == '/api/devices') {
          sent = jsonDecode(r.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'device_token': 't0k'}), 201);
        }
        return _ok(r.url);
      }),
      baseUrl: 'http://x',
    );
    await tester.pumpWidget(await _app(api));
    await tester.pumpAndSettle();

    final agree = find.widgetWithText(FilledButton, 'Setuju dan lanjut');
    expect(tester.widget<FilledButton>(agree).onPressed, isNull);
    // Location and age are required; pemda sharing is optional (MB-16).
    for (final label in ['Peringatan di sekitar saya', '18 tahun ke atas']) {
      final box = find.textContaining(label);
      await tester.ensureVisible(box);
      await tester.tap(box);
      await tester.pump();
    }
    expect(find.text('Tidak setuju, pilih wilayah sendiri'), findsNothing);
    // Sharing with pemda asks for a name before agreeing is possible.
    final pemda = find.textContaining('Bagikan nama dan nomor HP');
    await tester.ensureVisible(pemda);
    await tester.tap(pemda);
    await tester.pump();
    expect(tester.widget<FilledButton>(agree).onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'Warga Contoh');
    await tester.pumpAndSettle();
    await tester.ensureVisible(agree);
    await tester.pumpAndSettle();
    await tester.tap(agree);
    // Registration awaits real futures (location plugin, mock HTTP).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    expect(sent?['consent_alerts'], isTrue);
    expect(sent?['consent_pemda'], isTrue);
    expect(sent?['name'], 'Warga Contoh');
    // The phone number step comes next and may be skipped.
    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(sent?['policy_version'], DeviceSession.policyVersion);
    expect((await DeviceSession.load()).token, 't0k');
    // SOS (help request) sits in the top-right menu with settings.
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('SOS · Minta bantuan'), findsOneWidget);
  });

  testWidgets('settings has one row per section, each opening its details', (
    tester,
  ) async {
    _tall(tester);
    await tester.pumpWidget(
      await _app(
        GeosigaApi(
          client: MockClient((r) async => _ok(r.url)),
          baseUrl: 'http://x',
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Read-aloud lives inside the menu, not beside it (UI-06).
    expect(find.byTooltip('Bacakan halaman'), findsNothing);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Bacakan halaman'), findsOneWidget);
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();

    expect(find.byType(Switch), findsNothing);
    expect(find.text('Keluar'), findsOneWidget);
    for (final (row, controls) in [
      (
        'Aksesibilitas',
        ['Kontras tinggi', 'Getar saat menekan', 'Kecepatan suara'],
      ),
      (
        'Privasi',
        ['Bagikan nama dan nomor HP ke pemda/BPBD', 'Kebijakan privasi'],
      ),
      // Debug test build: says honestly that the model is not included.
      ('AI offline', ['tidak dipasang']),
    ]) {
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      for (final c in controls) {
        expect(find.textContaining(c), findsOneWidget);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('phone number is verified in place on the privacy page', (
    tester,
  ) async {
    _tall(tester);
    SharedPreferences.setMockInitialValues({
      ..._consented,
      'consent_pemda': true,
    });
    final session = await DeviceSession.load();
    final api = GeosigaApi(
      client: MockClient(
        (r) async => http.Response(jsonEncode({'message': 'ok'}), 200),
      ),
      baseUrl: 'http://x',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PrivacySettingsPage(api: api, session: session),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '081200000000');
    await tester.tap(find.text('Kirim kode SMS'));
    await tester.pump();
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Verifikasi'));
    await tester.pumpAndSettle();

    expect(session.phoneVerified, isTrue);
    expect(find.textContaining('Sudah terverifikasi'), findsOneWidget);
    expect(find.text('Privasi'), findsOneWidget);
  });

  testWidgets('logging out deletes server data and asks consent again', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'consent_choice': 'granted',
      'consent_policy': DeviceSession.policyVersion,
      'device_token': 't0k',
    });
    String? deleted;
    final api = GeosigaApi(
      client: MockClient((r) async {
        if (r.method == 'DELETE') {
          deleted = r.headers['Authorization'];
          return http.Response('', 204);
        }
        return _ok(r.url);
      }),
      baseUrl: 'http://x',
    );
    await tester.pumpWidget(await _app(api));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsNothing);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    final logout = find.text('Keluar');
    await tester.tap(logout);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(deleted, 'Bearer t0k');
    expect(find.text('Setuju dan lanjut'), findsOneWidget);
  });

  testWidgets('news tab lists official releases with source', (tester) async {
    final api = GeosigaApi(
      client: MockClient((r) async {
        if (r.url.path.endsWith('/news')) {
          return http.Response(
            jsonEncode({
              'news': [
                {
                  'kind': 'laporan_khusus',
                  'title': 'Siaran Pers Contoh',
                  'url': 'https://example.org/a',
                  'published_at': '2026-01-02T03:04:00Z',
                  'ai_summary': null,
                },
              ],
              'meta': _meta,
            }),
            200,
          );
        }
        return _ok(r.url);
      }),
      baseUrl: 'http://x',
    );
    await tester.pumpWidget(await _app(api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berita').last);
    await tester.pumpAndSettle();

    expect(find.text('Siaran Pers Contoh'), findsOneWidget);
    expect(find.textContaining('Terbit '), findsOneWidget);
    expect(find.text('Buka sumber asli'), findsOneWidget);
  });

  testWidgets('typed question is answered by the online assistant', (
    tester,
  ) async {
    // Tall screen so the answer below the intro and chips is built.
    _tall(tester);
    Map<String, dynamic>? asked;
    final api = GeosigaApi(
      client: MockClient((r) async {
        if (r.url.path.endsWith('/assistant/ask')) {
          asked = jsonDecode(r.body) as Map<String, dynamic>;
          // Slow server, so the pending bubble can be checked.
          await Future<void>.delayed(const Duration(seconds: 1));
          return http.Response(
            jsonEncode({
              'mode': 'ai',
              'answer': 'Contoh berstatus Level III (Siaga).',
              'sources': ['MAGMA Indonesia, PVMBG'],
              'meta': {
                'label': 'AI daring (z.ai)',
                'disclaimer': 'GEOSIGA bukan kanal peringatan resmi.',
              },
            }),
            200,
          );
        }
        return _ok(r.url);
      }),
      baseUrl: 'http://x',
    );
    await tester.pumpWidget(await _app(api));
    await tester.pumpAndSettle();
    // Home grid offers simulation and news instead of assistant and contacts.
    expect(find.text('Simulasi'), findsOneWidget);
    expect(find.text('Kontak Darurat'), findsNothing);
    await tester.tap(find.byTooltip('Asisten AI'));
    // The assistant loads its stored package with real futures.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Gunung Contoh aman?');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pump();
    // The question shows at once, with what the assistant is doing.
    expect(find.text('Gunung Contoh aman?'), findsOneWidget);
    expect(find.textContaining('Berpikir · '), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    expect(asked, {'question': 'Gunung Contoh aman?'});
    expect(find.textContaining('Berpikir · '), findsNothing);
    expect(find.text('AI DARING'), findsOneWidget);
    expect(find.text('Contoh berstatus Level III (Siaga).'), findsOneWidget);
    expect(find.textContaining('bukan kanal peringatan resmi'), findsWidgets);
  });
}
