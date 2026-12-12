import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/alert_inbox.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/evac_package.dart';
import 'package:geosiga/core/geosiga_api.dart';
import 'package:geosiga/core/push.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a pushed alert is stored for offline use at once', () async {
    SharedPreferences.setMockInitialValues({
      'consent_choice': 'granted',
      'consent_policy': DeviceSession.policyVersion,
      'point_lat': -7.58,
      'point_lng': 110.29,
    });
    final asked = <String>[];
    final api = GeosigaApi(
      baseUrl: 'http://test',
      client: MockClient((r) async {
        asked.add(r.url.path);
        final body = switch (r.url.path) {
          '/api/regions' => {
            'regions': [
              {'slug': 'kabupaten-magelang'},
            ],
          },
          '/api/regions/kabupaten-magelang' => {
            'slug': 'kabupaten-magelang',
            'name': 'Kabupaten Magelang',
            'assembly_points': [
              {'name': 'Balai Desa', 'latitude': -7.58, 'longitude': 110.29},
            ],
          },
          '/api/guidance' => {'templates': []},
          '/api/alerts/42/guidance' => {
            'guidance': {
              'steps': ['Ikuti arahan petugas.'],
              'mode': 'template',
            },
          },
          _ => null,
        };
        return body == null
            ? http.Response('', 404)
            : http.Response(jsonEncode(body), 200);
      }),
    );

    // FCM data payload as SendAlertPush sends it: every value a string.
    await Push.prepareOffline(api, {
      'alert_id': '42',
      'kind': 'volcano',
      'tier': '2',
      'title': 'Merapi: Level III (Siaga)',
      'official_level': 'Level III (Siaga)',
      'source': 'MAGMA',
    });

    // Network gone: everything below is read from the phone only.
    final package = await EvacPackage.load();
    expect(package.assemblyPoints.single['name'], 'Balai Desa');
    expect(package.alertGuidance['42'], isNotNull);
    final alert = await AlertInbox.find('42');
    expect(alert?['tier'], 2);
    expect(alert?['official_level'], 'Level III (Siaga)');
    expect(asked, contains('/api/alerts/42/guidance'));
  });
}
