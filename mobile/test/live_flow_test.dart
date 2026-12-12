import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/geosiga_api.dart';
import 'package:geosiga/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// UI-07: what the app says about the user's surroundings. Synthetic server
// responses; no network.

Map<String, dynamic> _alert(
  int id,
  String kind,
  int tier, {
  bool near = false,
  Duration age = const Duration(hours: 1),
}) => {
  'id': id,
  'kind': kind,
  'tier': tier,
  'title': 'Contoh $kind $id',
  'official_level': null,
  'source': kind == 'volcano' ? 'MAGMA' : 'BMKG',
  'published_at': DateTime.now().subtract(age).toIso8601String(),
  'for_you': near,
};

Future<void> _open(
  WidgetTester tester,
  List<Map<String, dynamic>> alerts, {
  bool located = true,
  bool stale = false,
}) async {
  tester.view.physicalSize = const Size(1080, 9000);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({
    'consent_choice': 'granted',
    'consent_policy': DeviceSession.policyVersion,
    'device_token': 't0k',
    if (located) 'point_lat': -7.5,
    if (located) 'point_lng': 110.2,
  });
  final meta = {'stale': stale, 'feeds': {}};
  final api = GeosigaApi(
    baseUrl: 'http://x',
    client: MockClient((r) async {
      final body = switch (r.url.path) {
        '/api/status' => {
          'volcanoes': [
            {
              'name': 'Contoh',
              'level': 3,
              'status': 'Level III (Siaga)',
              'valid_from': '2026-01-02T00:00:00Z',
            },
            {
              'name': 'Lain',
              'level': 1,
              'status': 'Level I (Normal)',
              'valid_from': null,
            },
          ],
          'meta': meta,
        },
        '/api/alerts' => {'alerts': alerts, 'meta': meta},
        '/api/guidance' => {'templates': []},
        '/api/regions' => {'regions': []},
        _ => null,
      };
      return body == null
          ? http.Response('', 404)
          : http.Response(jsonEncode(body), 200);
    }),
  );
  await tester.pumpWidget(
    GeosigaApp(session: await DeviceSession.load(), api: api),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(AndroidFlutterLocalNotificationsPlugin.registerWith);

  testWidgets('no nearby alert: Aman, no action panel, calm evacuation tab', (
    tester,
  ) async {
    await _open(tester, [_alert(1, 'earthquake', 3)]);

    expect(find.text('Aman'), findsOneWidget);
    expect(find.text('Apa yang harus saya lakukan?'), findsNothing);
    await tester.tap(find.text('Evakuasi'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada bencana di sekitar Anda'), findsOneWidget);
    expect(find.textContaining('bukan zona resmi'), findsOneWidget);
  });

  testWidgets('dot is red when online but official data is late', (
    tester,
  ) async {
    await _open(tester, const [], stale: true);
    await tester.tap(find.byTooltip('Status data: ada data yang belum masuk'));
    await tester.pump();
    expect(find.textContaining('sebagian data belum masuk'), findsOneWidget);
  });

  testWidgets('never Aman with stale data or an unknown position', (
    tester,
  ) async {
    await _open(tester, const [], stale: true);
    expect(find.text('Aman'), findsNothing);
    expect(find.textContaining('belum bisa dipastikan'), findsOneWidget);
  });

  testWidgets('unknown position asks for GPS instead of saying Aman', (
    tester,
  ) async {
    await _open(tester, const [], located: false);
    // The location plugin is missing here; its answer needs real time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aman'), findsNothing);
    expect(find.text('Keadaan sekitar belum diketahui'), findsOneWidget);
  });

  testWidgets('tier 1 nearby is a notice without an evacuation procedure', (
    tester,
  ) async {
    await _open(tester, [_alert(1, 'volcano', 1, near: true)]);

    expect(find.text('Perhatian di sekitar Anda'), findsOneWidget);
    expect(find.text('Apa yang harus saya lakukan?'), findsNothing);
  });

  testWidgets('a nearby quake older than a day no longer counts', (
    tester,
  ) async {
    await _open(tester, [
      _alert(1, 'earthquake', 3, near: true, age: const Duration(hours: 30)),
    ]);
    expect(find.text('Aman'), findsOneWidget);
  });

  testWidgets('tier 2 nearby opens the procedure from home', (tester) async {
    await _open(tester, [_alert(1, 'volcano', 2, near: true)]);

    expect(find.text('Bencana di sekitar Anda'), findsOneWidget);
    await tester.tap(find.text('Buka langkah dan rute'));
    await tester.pumpAndSettle();
    expect(find.text('Menuju titik aman'), findsOneWidget);
  });

  testWidgets('grid has the agreed seven shortcuts', (tester) async {
    await _open(tester, const []);
    for (final label in [
      'Peta Risiko',
      'Jalur Evakuasi',
      'Gunung Api',
      'Edukasi',
      'Simulasi',
    ]) {
      expect(find.text(label), findsWidgets);
    }
    // Also tabs: once in the grid, once in the bar.
    expect(find.text('Waspada'), findsNWidgets(2));
    expect(find.text('Berita'), findsNWidgets(2));
    expect(find.textContaining('Offline'), findsNothing);
  });

  testWidgets('Waspada counts per category and filters on tap', (tester) async {
    await _open(tester, [
      _alert(1, 'volcano', 2),
      _alert(2, 'earthquake', 1),
      _alert(3, 'earthquake', 2),
    ]);
    await tester.tap(find.text('Waspada').last);
    await tester.pumpAndSettle();

    expect(find.text('Contoh volcano 1'), findsOneWidget);
    await tester.tap(find.text('Gempa bumi'));
    await tester.pumpAndSettle();
    expect(find.text('Contoh volcano 1'), findsNothing);
    expect(find.textContaining('Contoh earthquake'), findsNWidgets(2));
  });

  testWidgets('Gunung Api lists official levels verbatim and filters', (
    tester,
  ) async {
    await _open(tester, const []);
    await tester.tap(find.text('Gunung Api'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Level III (Siaga)'), findsOneWidget);
    expect(find.textContaining('Berlaku sejak 02/01/2026'), findsOneWidget);
    expect(find.textContaining('Sumber: MAGMA Indonesia'), findsOneWidget);
    await tester.tap(find.text('Level I'));
    await tester.pumpAndSettle();
    expect(find.text('Lain'), findsOneWidget);
    expect(find.text('Contoh'), findsNothing);
  });

  testWidgets('home fits a small phone with large text', (tester) async {
    await _open(tester, [_alert(1, 'volcano', 2, near: true)]);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    for (final tab in ['Evakuasi', 'Waspada', 'Beranda']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
  });
}
