import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga/core/device_session.dart';
import 'package:geosiga/core/evac_package.dart';
import 'package:geosiga/core/evac_route.dart';
import 'package:geosiga/core/geosiga_api.dart';
import 'package:geosiga_map/geosiga_map.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

RouteOption _option(
  String name,
  double lat, {
  double? metres = 1000,
  bool computed = false,
}) => RouteOption({
  'name': name,
  'latitude': lat,
  'longitude': 110.0,
  'computed': computed,
}, metres == null ? null : RouteResult(points: const [], metres: metres));

void main() {
  bool inZone(LatLng p) => p.latitude > 0; // positive latitude = inside
  final safe = _option('aman', -9, computed: true);
  List<String> names(List<RouteOption> pemda, String kind, RouteOption? s) => [
    for (final o in EvacRoutes.rank(pemda, s, kind: kind, inZone: inZone))
      o.name,
  ];

  test('reachable pemda points replace the computed safe point', () {
    final pemda = [
      _option('jauh', -2, metres: 5000),
      _option('dekat', -1),
      _option('tanpa jalan', -3, metres: null),
    ];
    expect(names(pemda, 'volcano', safe), [
      'dekat',
      'jauh',
      'aman',
      'tanpa jalan',
    ]);
  });

  test('a volcano evacuation never leads to a point inside the zone', () {
    expect(names([_option('zona', 1)], 'volcano', safe), ['aman']);
    expect(names([_option('zona', 1)], 'volcano', null), isEmpty);
    expect(names([_option('zona', 1)], 'earthquake', null), ['zona']);
  });

  test('no destination inside a zone is never reported as outside it', () {
    final text = EvacRoutes.noDestination(
      kind: 'volcano',
      known: true,
      inside: true,
    );
    expect(text, contains('di dalam zona bahaya'));
    expect(text, isNot(contains('di luar')));
  });

  test('distance to a long straight road is measured between corners', () {
    const road = [LatLng(0, 0), LatLng(0, 0.01)]; // about 1.1 km
    expect(distanceToPath(const LatLng(0, 0.005), road), lessThan(1));
    expect(distanceToPath(const LatLng(0.001, 0.005), road), closeTo(111, 2));
  });

  test('dotted stretch to the road only before setting off', () {
    const road = [LatLng(0, 0), LatLng(0, 0.01)];
    expect(beforeRoute(const LatLng(0.0005, -0.0005), road), isTrue);
    expect(beforeRoute(const LatLng(0, 0), road), isTrue);
    expect(beforeRoute(const LatLng(0.0001, 0.004), road), isFalse);
  });

  test('a far road is said to be outside the route length', () {
    const r = RouteResult(
      points: [LatLng(0, 0), LatLng(0, 0.01)],
      metres: 1113,
    );
    expect(offRoadNote(r, const LatLng(0.0001, 0)), isEmpty);
    expect(offRoadNote(r, const LatLng(0, -0.02)), contains('2,2 km'));
  });

  test('a quake with tsunami potential gets the tsunami steps', () {
    final p = EvacPackage(
      null,
      const [
        {'kind': 'earthquake', 'tier': 1, 'title': 'gempa'},
        {'kind': 'tsunami', 'tier': 3, 'title': 'tsunami'},
      ],
      const {},
      null,
    );
    String? title(int tier) =>
        p.guidanceFor({'id': 1, 'kind': 'earthquake', 'tier': tier})?['title']
            as String?;
    expect(title(1), 'gempa');
    expect(title(3), 'tsunami');
  });

  test(
    'moving while offline keeps the last nearby alerts, not current',
    () async {
      SharedPreferences.setMockInitialValues({});
      var online = true;
      final api = GeosigaApi(
        baseUrl: 'http://x',
        client: MockClient(
          (r) async => online
              ? http.Response('{"alerts":[{"id":1}],"meta":{}}', 200)
              : throw http.ClientException('offline'),
        ),
      );
      await api.load('alerts?lat=-7.55&lng=110.30');
      online = false;
      final p = await api.load('alerts?lat=-7.60&lng=110.28');
      expect(p.notCurrent, isTrue);
      expect((p.body['alerts'] as List).length, 1);
    },
  );

  test('stored steps follow the newest recommendation', () async {
    SharedPreferences.setMockInitialValues({});
    var step = 'Radius 7 km.';
    var up = true;
    final api = GeosigaApi(
      baseUrl: 'http://x',
      client: MockClient((r) async {
        if (!up) throw http.ClientException('offline');
        return http.Response(
          r.url.path.endsWith('/alerts/1/guidance')
              ? '{"guidance":{"steps":["$step"]}}'
              : '{"templates":[]}',
          200,
        );
      }),
    );
    const alert = {'id': 1, 'kind': 'volcano', 'tier': 2};
    Future<Object?> steps() async {
      await EvacPackage.refresh(api, await DeviceSession.load(), [alert]);
      return (await EvacPackage.load()).guidanceFor(alert)?['steps'];
    }

    expect(await steps(), ['Radius 7 km.']);
    step = 'Radius 5 km.';
    expect(await steps(), ['Radius 5 km.']);
    up = false;
    expect(await steps(), ['Radius 5 km.']); // offline keeps the last steps
    expect(EvacPackage.failed, isTrue);
  });
}
