/// GEOSIGA map library: offline vector base map of Kabupaten Magelang with
/// zone, point, and route layers, plus on-device A* walking routes.
/// See plan/rancangan-peta-dan-rute.md and plan/PM/KEPUTUSAN.md (11 Des 2026).
library;

export 'package:flutter_map/flutter_map.dart'
    show
        CameraFit,
        DisabledMapCachingProvider,
        FlutterMap,
        InteractionOptions,
        InteractiveFlag,
        LatLngBounds,
        MapController,
        MapOptions,
        Marker,
        MarkerLayer,
        NetworkTileProvider,
        OverlayImage,
        Polygon,
        PolygonLayer,
        TileLayer;
export 'package:latlong2/latlong.dart' show Distance, LatLng, LengthUnit;

export 'src/base_map.dart';
export 'src/geosiga_map_view.dart';
export 'src/hazard.dart';
export 'src/road_graph.dart';
export 'src/route_steps.dart';
export 'src/straight_line.dart';
