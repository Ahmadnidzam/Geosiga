import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/geosiga_api.dart';
import 'package:geosiga/features/consent/phone_page.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

// MB-15: resend goes to the same number after a 60 s wait; "Ubah nomor" unlocks the fields.
void main() {
  testWidgets('resend waits 60 s, change number unlocks the form', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final sent = <String>[];
    final api = GeosigaApi(
      baseUrl: 'http://test',
      client: MockClient((r) async {
        sent.add(r.body);
        return http.Response(
          '{"message":"Kode verifikasi dikirim lewat SMS."}',
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: PhonePage(api: api, session: await DeviceSession.load()),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'Ani');
    await tester.enterText(find.byType(TextField).at(1), '081234567890');
    await tester.tap(find.text('Kirim kode SMS'));
    await tester.pump();
    expect(sent, hasLength(1));
    expect(find.text('Kirim ulang kode (60 detik)'), findsOneWidget);

    await tester.tap(find.text('Kirim ulang kode (60 detik)'));
    await tester.pump();
    expect(sent, hasLength(1), reason: 'disabled during the wait');

    await tester.pump(const Duration(seconds: 60));
    await tester.tap(find.text('Kirim ulang kode'));
    await tester.pump();
    expect(sent, hasLength(2));
    expect(sent.last, contains('081234567890'));

    await tester.tap(find.text('Ubah nomor'));
    await tester.pump();
    expect(find.text('Kirim kode SMS'), findsOneWidget);
    expect(find.text('Ubah nomor'), findsNothing);
  });
}
