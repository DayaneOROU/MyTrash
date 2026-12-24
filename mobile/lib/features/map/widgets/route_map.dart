import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/route_response.dart';
import '../map_constants.dart';

const Color _routeBlue = Color(0xFF2563EB);

class CollectorRouteMap extends StatelessWidget {
  const CollectorRouteMap({
    super.key,
    required this.route,
    this.interactive = true,
    this.mapPadding = const EdgeInsets.all(48),
  });

  final RouteResponse route;
  final bool interactive;
  final EdgeInsets mapPadding;

  @override
  Widget build(BuildContext context) {
    final start = LatLng(route.start.latitude, route.start.longitude);
    final stops = [
      for (final step in route.steps) LatLng(step.latitude, step.longitude),
    ];
    final allPoints = [start, ...stops];
    final sameSpot = allPoints.every(
      (p) => p.latitude == start.latitude && p.longitude == start.longitude,
    );
    final line = [for (final p in route.geometry) LatLng(p[0], p[1])];
    final flags = interactive ? InteractiveFlag.all : InteractiveFlag.none;

    final options = sameSpot
        ? MapOptions(
            initialCenter: start,
            initialZoom: 17,
            interactionOptions: InteractionOptions(flags: flags),
          )
        : MapOptions(
            initialCameraFit: CameraFit.coordinates(
              coordinates: allPoints,
              padding: mapPadding,
              maxZoom: 17,
            ),
            interactionOptions: InteractionOptions(flags: flags),
          );

    return FlutterMap(
      key: ObjectKey(route),
      options: options,
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: osmUserAgentPackageName,
        ),
        if (line.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(points: line, strokeWidth: 5, color: _routeBlue),
            ],
          ),
        MarkerLayer(
          markers: [
            Marker(
              point: start,
              width: 54,
              height: 54,
              alignment: Alignment.center,
              child: const _CollectorPositionMarker(),
            ),
            for (var i = 0; i < stops.length; i++)
              Marker(
                point: stops[i],
                width: 34,
                height: 34,
                alignment: Alignment.center,
                child: _StopNumberMarker(number: route.steps[i].step),
              ),
          ],
        ),
        SimpleAttributionLayer(
          builder: (_) => const Text('OpenStreetMap contributors'),
        ),
      ],
    );
  }
}

class _StopNumberMarker extends StatelessWidget {
  const _StopNumberMarker({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Arrêt $number',
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.danger,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: AppTheme.text.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          '$number',
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _CollectorPositionMarker extends StatelessWidget {
  const _CollectorPositionMarker();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Votre position',
      child: Center(
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _routeBlue.withValues(alpha: 0.18),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _routeBlue,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: _routeBlue.withValues(alpha: 0.45),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.local_shipping, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}
