import 'dart:convert';
import 'dart:typed_data';

import 'package:latlong2/latlong.dart';

/// A named place drawn as a label (rank 3 town, 2 village/suburb, 1 hamlet).
class Place {
  const Place(this.name, this.point, this.rank);

  final String name;
  final LatLng point;
  final int rank;
}

/// Simple vector base map read from `magelang_base.bin` (format in
/// tools/map-assets/build_magelang.py). © OpenStreetMap contributors, ODbL.
class BaseMapData {
  BaseMapData._(this.major, this.minor, this.paths, this.water, this.places);

  final List<List<LatLng>> major;
  final List<List<LatLng>> minor;
  final List<List<LatLng>> paths;
  final List<List<LatLng>> water;
  final List<Place> places;

  static const attribution = '© OpenStreetMap contributors (ODbL)';

  factory BaseMapData.parse(ByteData data) {
    if (data.lengthInBytes < 4 ||
        String.fromCharCodes(data.buffer.asUint8List(data.offsetInBytes, 4)) !=
            'GSB1') {
      throw const FormatException('Not a GEOSIGA base map file');
    }
    var o = 4;
    int u32() => data.getUint32((o += 4) - 4, Endian.little);
    int i32() => data.getInt32((o += 4) - 4, Endian.little);

    List<List<LatLng>> layer() => List.generate(u32(), (_) {
      final n = u32();
      return List.generate(n, (_) {
        final lng = i32() / 1e5;
        return LatLng(i32() / 1e5, lng);
      }, growable: false);
    }, growable: false);

    final major = layer(), minor = layer(), paths = layer(), water = layer();
    final places = List.generate(u32(), (_) {
      final lat = i32() / 1e5, lng = i32() / 1e5;
      final rank = data.getUint8(o++);
      final len = data.getUint8(o++);
      final name = utf8.decode(
        data.buffer.asUint8List(data.offsetInBytes + o, len),
        allowMalformed: true,
      );
      o += len;
      return Place(name, LatLng(lat, lng), rank);
    }, growable: false);
    return BaseMapData._(major, minor, paths, water, places);
  }
}
