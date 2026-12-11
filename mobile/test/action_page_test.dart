import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/theme.dart';
import 'package:geosiga/features/action/action_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const alert = {
    'id': 7,
    'kind': 'volcano',
    'tier': 2,
    'title': 'Merapi',
    'official_level': 'Level III (Siaga)',
    'source': 'MAGMA',
    'published_at': '2026-01-02T00:00:00Z',
  };

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'evac_package': jsonEncode({
        'region': {'assembly_points': [], 'local_guides': []},
        'templates': [
          {
            'kind': 'volcano',
            'tier': 1,
            'title': 'Waspada',
            'steps': ['Langkah tier satu.'],
            'source': 'BNPB',
            'is_example': true,
          },
          {
            'kind': 'volcano',
            'tier': 2,
            'title': 'Siaga',
            'steps': ['Siapkan tas siaga.', 'Menuju titik kumpul.'],
            'source': 'BNPB',
            'is_example': true,
          },
        ],
        'alert_guidance': {},
        'saved_at': '2026-01-02T00:00:00Z',
      }),
    });
  });

  Future<void> open(WidgetTester tester, {bool simulation = false}) async {
    // Tall surface so the whole page (below the map) is built.
    tester.view.physicalSize = const Size(1080, 8000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: geosigaTheme(),
        home: ActionPage(alert: alert, simulation: simulation),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets(
    'shows stored template steps for the alert tier, labelled CONTOH',
    (tester) async {
      await open(tester);

      expect(find.text('Siapkan tas siaga.'), findsOneWidget);
      expect(find.text('Langkah tier satu.'), findsNothing);
      expect(find.text('Status resmi: Level III (Siaga)'), findsOneWidget);
      expect(find.textContaining('CONTOH'), findsOneWidget);
      expect(
        // No pemda points needed: the safe point is computed once GPS is known.
        find.textContaining('Lokasi Anda belum didapat'),
        findsOneWidget,
      );
      expect(find.textContaining('SIMULASI'), findsNothing);
    },
  );

  testWidgets('simulation is labelled on the screen', (tester) async {
    await open(tester, simulation: true);

    expect(
      find.textContaining('SIMULASI · BUKAN PERINGATAN SUNGGUHAN'),
      findsOneWidget,
    );
    expect(find.text('SIMULASI · Tindakan'), findsOneWidget);
    expect(find.textContaining('bukan data MAGMA'), findsOneWidget);
    expect(find.textContaining('terbit'), findsNothing);
  });
}
