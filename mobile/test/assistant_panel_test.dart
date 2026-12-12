import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/geosiga_api.dart';
import 'package:geosiga/features/assistant/assistant_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'signal lost while the panel is open: data is not called current',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      var online = true;
      final api = GeosigaApi(
        baseUrl: 'http://x',
        client: MockClient((r) async {
          if (!online) throw http.ClientException('offline');
          return http.Response(
            jsonEncode({
              'alerts': [],
              'meta': {'stale': false},
            }),
            200,
          );
        }),
      );
      final session = await DeviceSession.load();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AssistantPanel(api: api, session: session, onClose: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      online = false;
      final status = find.text('Apa status terakhir dan kapan diperbarui?');
      await tester.ensureVisible(status);
      await tester.tap(status);
      await tester.pumpAndSettle();

      expect(find.textContaining('BUKAN data terkini'), findsOneWidget);
    },
  );
}
