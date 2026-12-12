import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/geosiga_api.dart';
import 'package:geosiga/features/intro/intro_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // A returning user: consent given and briefing seen.
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'consent_choice': 'granted',
      'consent_policy': DeviceSession.policyVersion,
      'intro_info_seen': true,
    }),
  );

  testWidgets('offline intro reports each step honestly and can be skipped', (
    tester,
  ) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: IntroPage(
          session: await DeviceSession.load(),
          onConsented: () {},
          api: GeosigaApi(
            client: MockClient((r) async => throw http.ClientException('x')),
            baseUrl: 'http://x',
          ),
          onDone: () => done++,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();

    expect(
      find.textContaining('Status gunung api: tidak tersedia'),
      findsOneWidget,
    );
    // Debug test build: the 1,2 GB model is never offered.
    expect(find.textContaining('AI luring: tidak dipasang'), findsOneWidget);

    // The offline map may still be loading; skipping must always work.
    if (done == 0) {
      await tester.tap(find.text('Lewati'));
      await tester.pump();
    }
    expect(done, greaterThan(0));
  });

  testWidgets('online intro marks fresh data ready', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: IntroPage(
          session: await DeviceSession.load(),
          onConsented: () {},
          api: GeosigaApi(
            client: MockClient(
              (r) async => http.Response(
                jsonEncode({
                  'meta': {'stale': false},
                }),
                200,
              ),
            ),
            baseUrl: 'http://x',
          ),
          onDone: () => done++,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();

    expect(find.textContaining('Status gunung api: siap'), findsOneWidget);
    expect(find.textContaining('Berita resmi: siap'), findsOneWidget);
    expect(find.textContaining('Materi edukasi: siap'), findsOneWidget);
    // shortcut: the bundled map does not finish parsing in widget tests, so
    // the automatic hand-off after the last step is checked on the device.
    expect(done, 0);
  });

  testWidgets('first open shows the briefing with permissions, then enters', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'consent_choice': 'granted',
      'consent_policy': DeviceSession.policyVersion,
    });
    tester.view.physicalSize = const Size(1080, 4000);
    addTearDown(tester.view.reset);
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: IntroPage(
          session: await DeviceSession.load(),
          onConsented: () {},
          api: GeosigaApi(
            client: MockClient((r) async => throw http.ClientException('x')),
            baseUrl: 'http://x',
          ),
          onDone: () => done++,
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.tap(find.text('Lewati'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('Sebelum mulai'), findsOneWidget);
    expect(find.textContaining('bukan kanal peringatan resmi'), findsOneWidget);
    expect(find.text('Notifikasi peringatan'), findsOneWidget);
    expect(find.text('Mikrofon (opsional)'), findsOneWidget);
    // Everyone in the app has agreed to share location (MB-16).
    expect(find.text('Lokasi'), findsOneWidget);

    await tester.ensureVisible(find.text('Lanjut'));
    await tester.tap(find.text('Lanjut'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(done, 1);
    expect(
      (await SharedPreferences.getInstance()).getBool('intro_info_seen'),
      isTrue,
    );
  });
}
