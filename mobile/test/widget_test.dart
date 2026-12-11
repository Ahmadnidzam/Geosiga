import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/geosiga_api.dart';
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

// A user who already declined and picked a region manually.
const _declined = {
  'consent_choice': 'declined',
  'consent_policy': DeviceSession.policyVersion,
  'region_slug': 'kab-a',
  'region_name': 'Kabupaten A',
};

/// Tall screen so everything on the scrolling home page is built.
void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 9000);
  addTearDown(tester.view.reset);
}

Future<Widget> _app(GeosigaApi api) async =>
    GeosigaApp(session: await DeviceSession.load(), api: api);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(_declined));

  testWidgets('home shows status verbatim with source and disclaimer', (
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

    expect(
      find.textContaining('Level III (Siaga) · berlaku sejak 02/01/2026'),
      findsOneWidget,
    );
    expect(find.textContaining('bukan kanal peringatan resmi'), findsWidgets);
    expect(find.textContaining('Sumber: MAGMA Indonesia, PVMBG'), findsWidgets);
    // Status card on top: the highest level, verbatim.
    expect(find.text('Status Gunung Contoh'), findsOneWidget);
    expect(find.text('Level III (Siaga)'), findsOneWidget);
    expect(find.textContaining('1 gunung api lain'), findsOneWidget);
    expect(find.textContaining('tidak terkini'), findsNothing);
  });

  testWidgets('offline falls back to stored copy labelled not current', (
    tester,
  ) async {
    _tall(tester);
    var online = true;
    final api = GeosigaApi(
      client: MockClient(
        (r) async =>
            online ? _ok(r.url) : throw http.ClientException('offline'),
      ),
      baseUrl: 'http://x',
    );
    await api.load('status');
    await api.load('alerts?region=kab-a');
    online = false;

    await tester.pumpWidget(await _app(api));
    await tester.pumpAndSettle();

    // Snackbar announces it once; the footer keeps marking it after the snackbar goes.
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('Data tidak terkini'), findsOneWidget);
    // Both the status card and the footer say so.
    expect(find.textContaining('TIDAK TERKINI'), findsNWidgets(2));
    expect(find.textContaining('Level III (Siaga)'), findsWidgets);
  });

  testWidgets('no data at all says unavailable', (tester) async {
    await tester.pumpWidget(
      await _app(
        GeosigaApi(
          client: MockClient((r) async => throw http.ClientException('x')),
          baseUrl: 'http://x',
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
    for (final label in ['Peringatan di sekitar saya', '18 tahun ke atas']) {
      final box = find.textContaining(label);
      await tester.ensureVisible(box);
      await tester.tap(box);
      await tester.pump();
    }
    await tester.pump();
    await tester.ensureVisible(agree);
    await tester.tap(agree);
    // Registration awaits real futures (location plugin, mock HTTP).
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    expect(sent?['consent_alerts'], isTrue);
    expect(sent?['consent_pemda'], isFalse);
    expect(sent?['policy_version'], DeviceSession.policyVersion);
    expect(find.byTooltip('Minta bantuan'), findsOneWidget);
    expect((await DeviceSession.load()).token, 't0k');
  });

  testWidgets('withdrawing all consent deletes server data and asks again', (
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

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cabut semua persetujuan dan hapus data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cabut dan hapus'));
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
    await tester.tap(find.text('Berita'));
    await tester.pumpAndSettle();

    expect(find.text('Siaran Pers Contoh'), findsOneWidget);
    expect(
      find.textContaining('MAGMA Indonesia, PVMBG · terbit'),
      findsOneWidget,
    );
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
    await tester.tap(find.text('Asisten AI'));
    // The assistant loads its stored package with real futures.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Gunung Contoh aman?');
    await tester.tap(find.byTooltip('Kirim'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    expect(asked, {'question': 'Gunung Contoh aman?', 'region': 'kab-a'});
    expect(find.text('AI DARING'), findsOneWidget);
    expect(find.text('Contoh berstatus Level III (Siaga).'), findsOneWidget);
    expect(find.textContaining('bukan kanal peringatan resmi'), findsWidgets);
  });
}
