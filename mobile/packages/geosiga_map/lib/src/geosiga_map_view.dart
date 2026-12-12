import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'base_map.dart';
import 'road_graph.dart';

enum MapPointKind { user, assembly, destination }

class MapPoint {
  const MapPoint(this.point, this.kind, this.label);

  final LatLng point;
  final MapPointKind kind;
  final String label;
}

/// Four layers over the offline base map (plan/rancangan-peta-dan-rute.md):
/// base map (never replaced), zones, points, route.
class GeosigaMapView extends StatelessWidget {
  const GeosigaMapView({
    super.key,
    required this.base,
    this.points = const [],
    this.zones = const [],
    this.route,
    this.center,
    this.onTapPoint,
    this.overlays = const [],
    this.controller,
    this.zoom = 13,
    this.interactive = true,
  });

  final BaseMapData base;
  final List<MapPoint> points;
  final List<List<LatLng>> zones;
  final RouteResult? route;
  final LatLng? center;
  final ValueChanged<MapPoint>? onTapPoint;

  /// PVMBG hazard tiles (HazardLayer.overlays), under routes and markers.
  final List<OverlayImage> overlays;
  final MapController? controller;
  final double zoom;

  /// False for small previews: no pan or zoom.
  final bool interactive;

  static const _paper = Color(0xFFF4EFE4);
  static const _accent = Color(0xFF234A7A);
  static const _danger = Color(0xFF9B2C1F);
  static const _route = Color(0xFF2F6FD6);

  @override
  Widget build(BuildContext context) {
    final fallback = base.major.isNotEmpty
        ? base.major.first.first
        : const LatLng(-7.5, 110.25);
    return ColoredBox(
      color: _paper,
      child: FlutterMap(
        mapController: controller,
        options: MapOptions(
          initialCenter: center ?? fallback,
          initialZoom: zoom,
          // A preview cannot be panned, so it must show the whole route.
          initialCameraFit: !interactive && route != null
              ? CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints([?center, ...route!.points]),
                  padding: const EdgeInsets.all(32),
                  maxZoom: 16,
                )
              : null,
          interactionOptions: InteractionOptions(
            flags: interactive
                ? InteractiveFlag.all & ~InteractiveFlag.rotate
                : InteractiveFlag.none,
          ),
          minZoom: 9,
          maxZoom: 18,
          backgroundColor: _paper,
        ),
        children: [
          _ByZoom(base: base),
          if (overlays.isNotEmpty) OverlayImageLayer(overlayImages: overlays),
          if (zones.isNotEmpty)
            PolygonLayer(
              polygons: [
                for (final z in zones)
                  Polygon(
                    points: z,
                    color: _danger.withValues(alpha: 0.15),
                    borderColor: _danger,
                    borderStrokeWidth: 2,
                  ),
              ],
            ),
          if (route != null)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: route!.points,
                  strokeWidth: 10,
                  color: const Color(0xFF15325A),
                ),
                Polyline(points: route!.points, strokeWidth: 6, color: _route),
                // Off-road stretch from the user to the first road, dotted;
                // gone once the user is under way.
                for (final u in points.where(
                  (p) =>
                      p.kind == MapPointKind.user &&
                      beforeRoute(p.point, route!.points),
                ))
                  Polyline(
                    points: [u.point, route!.points.first],
                    strokeWidth: 4,
                    color: _route,
                    pattern: const StrokePattern.dotted(),
                  ),
              ],
            ),
          MarkerLayer(
            markers: [
              for (final p in points)
                Marker(
                  point: p.point,
                  width: 48,
                  height: 48,
                  child: Semantics(
                    label: switch (p.kind) {
                      MapPointKind.user => 'Posisi Anda',
                      MapPointKind.destination => 'Tujuan ${p.label}',
                      MapPointKind.assembly => 'Titik kumpul ${p.label}',
                    },
                    button: onTapPoint != null,
                    child: GestureDetector(
                      onTap: onTapPoint == null ? null : () => onTapPoint!(p),
                      child: switch (p.kind) {
                        MapPointKind.user => const _UserDot(),
                        MapPointKind.destination => const Icon(
                          Icons.location_on,
                          size: 44,
                          color: _danger,
                          shadows: [Shadow(color: Colors.white, blurRadius: 6)],
                        ),
                        MapPointKind.assembly => const Icon(
                          Icons.flag,
                          size: 32,
                          color: _accent,
                          shadows: [Shadow(color: Colors.white, blurRadius: 6)],
                        ),
                      },
                    ),
                  ),
                ),
            ],
          ),
          // Own label instead of SimpleAttributionWidget: that one is a fixed
          // Row that overflows with large system text.
          Align(
            alignment: Alignment.bottomLeft,
            child: Container(
              color: const Color(0xCCFFFFFF),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: const Text(
                BaseMapData.attribution,
                style: TextStyle(fontSize: 12, color: Color(0xFF1F1D1A)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Base layers shown by zoom level so the phone draws only what is readable.
class _ByZoom extends StatelessWidget {
  const _ByZoom({required this.base});

  final BaseMapData base;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final z = camera.zoom;
    final bounds = camera.visibleBounds;
    final labels = base.places.where(
      (p) =>
          (p.rank >= 3 || (p.rank == 2 && z >= 12.5) || z >= 14.5) &&
          bounds.contains(p.point),
    );
    return Stack(
      children: [
        PolylineLayer(
          polylines: [
            if (z >= 11)
              for (final w in base.water)
                Polyline(
                  points: w,
                  strokeWidth: z >= 14 ? 2.5 : 1.2,
                  color: const Color(0xFF8FB3D9),
                ),
            if (z >= 14.5)
              for (final l in base.paths)
                Polyline(
                  points: l,
                  strokeWidth: 1,
                  color: const Color(0xFFC9BFA9),
                ),
            if (z >= 12)
              for (final l in base.minor)
                Polyline(
                  points: l,
                  strokeWidth: z >= 15 ? 3 : 1.4,
                  color: const Color(0xFFB5AC9A),
                ),
            for (final l in base.major)
              Polyline(
                points: l,
                strokeWidth: z >= 14 ? 5 : 2.5,
                color: const Color(0xFF8A8172),
              ),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final p in labels.take(150))
              Marker(
                point: p.point,
                width: 140,
                height: 24,
                child: Text(
                  p.name,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: p.rank >= 3 ? 14 : 12,
                    fontWeight: p.rank >= 3 ? FontWeight.w700 : FontWeight.w400,
                    color: const Color(0xFF2A2724),
                    shadows: const [
                      Shadow(color: Color(0xFFF4EFE4), blurRadius: 4),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Blue position dot with a white ring and soft halo.
class _UserDot extends StatelessWidget {
  const _UserDot();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: const Color(0xFF2F6FD6),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Color(0x552F6FD6), blurRadius: 0, spreadRadius: 10),
        ],
      ),
    ),
  );
}
