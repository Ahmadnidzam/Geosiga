import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:geosiga_map/geosiga_map.dart';

/// Checks the real assets built by tools/map-assets/build_magelang.py.
void main() {
  final graphFile = File('../../assets/map/magelang_graph.bin');
  final baseFile = File('../../assets/map/magelang_base.bin');

  test(
    'Magelang graph routes Muntilan to Mungkid on roads',
    () {
      final g = RoadGraph.parse(
        ByteData.sublistView(graphFile.readAsBytesSync()),
      );
      final watch = Stopwatch()..start();
      final walk = g.route(
        const LatLng(-7.5812, 110.2925),
        const LatLng(-7.5531, 110.2602),
      )!;
      final motor = g.route(
        const LatLng(-7.5812, 110.2925),
        const LatLng(-7.5531, 110.2602),
        mode: TravelMode.motor,
      )!;
      // ignore: avoid_print
      print(
        'nodes ${g.nodeCount}, walk ${walk.metres.round()} m, motor ${motor.metres.round()} m, ${watch.elapsedMilliseconds} ms',
      );
      expect(
        walk.metres,
        inInclusiveRange(4000, 9000),
      ); // straight line ~4.6 km
      expect(motor.metres, greaterThanOrEqualTo(walk.metres));
    },
    skip: graphFile.existsSync()
        ? false
        : 'run tools/map-assets/build_magelang.py first',
  );

  test(
    'Magelang base map parses with places',
    () {
      final b = BaseMapData.parse(
        ByteData.sublistView(baseFile.readAsBytesSync()),
      );
      expect(b.major, isNotEmpty);
      expect(b.places.any((p) => p.name.contains('Muntilan')), isTrue);
    },
    skip: baseFile.existsSync()
        ? false
        : 'run tools/map-assets/build_magelang.py first',
  );
}
