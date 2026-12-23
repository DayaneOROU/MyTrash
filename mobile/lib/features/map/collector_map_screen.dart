import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/state/load_state.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../models/route_response.dart';
import 'map_constants.dart';
import 'route_provider.dart';
import 'route_service.dart';
import 'widgets/stop_tile.dart';

class CollectorMapScreen extends StatelessWidget {
  const CollectorMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          RouteProvider(RouteService(context.read<ApiClient>()))..load(),
      child: const _CollectorMapView(),
    );
  }
}

class _CollectorMapView extends StatefulWidget {
  const _CollectorMapView();

  @override
  State<_CollectorMapView> createState() => _CollectorMapViewState();
}

class _CollectorMapViewState extends State<_CollectorMapView> {
  RouteProvider? _provider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<RouteProvider>();
    if (_provider != provider) {
      _provider?.removeListener(_onProviderChanged);
      _provider = provider..addListener(_onProviderChanged);
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  void _onProviderChanged() {
    final message = _provider?.refreshError;
    if (message == null || !mounted) return;
    _provider?.clearRefreshError();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RouteProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Itinéraire'),
        actions: [
          TextButton.icon(
            onPressed: provider.busy ? null : provider.load,
            icon: const Icon(Icons.refresh),
            label: const Text('Recalculer'),
          ),
        ],
      ),
      body: switch (provider.state) {
        LoadState.loading => const LoadingView(),
        LoadState.error => ErrorView(provider.error!, onRetry: provider.load),
        LoadState.ready => _content(context, provider),
      },
    );
  }

  Widget _content(BuildContext context, RouteProvider provider) {
    final route = provider.route!;
    if (route.steps.isEmpty) return const EmptyView('Rien à collecter');

    return Column(
      children: [
        if (route.mode == 'approximate')
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            color: Theme.of(context).colorScheme.tertiaryContainer,
            child: const Text('Itinéraire approximatif'),
          ),
        Expanded(flex: 3, child: _map(context, route)),
        Expanded(
          flex: 2,
          child: ListView(
            children: [
              for (final step in route.steps)
                StopTile(
                  key: ValueKey(step.id),
                  step: step,
                  onChanged: provider.load,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _map(BuildContext context, RouteResponse route) {
    final color = Theme.of(context).colorScheme.primary;
    final start = LatLng(route.start.latitude, route.start.longitude);
    final stops = [
      for (final step in route.steps) LatLng(step.latitude, step.longitude),
    ];
    final allPoints = [start, ...stops];
    final sameSpot = allPoints.every(
      (p) => p.latitude == start.latitude && p.longitude == start.longitude,
    );
    final line = [for (final p in route.geometry) LatLng(p[0], p[1])];

    return FlutterMap(
      key: ObjectKey(route),
      options: sameSpot
          ? MapOptions(initialCenter: start, initialZoom: 17)
          : MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: allPoints,
                padding: const EdgeInsets.all(48),
                maxZoom: 17,
              ),
            ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: osmUserAgentPackageName,
        ),
        if (line.length > 1)
          PolylineLayer(
            polylines: [Polyline(points: line, strokeWidth: 5, color: color)],
          ),
        MarkerLayer(
          markers: [
            Marker(
              point: start,
              child: Icon(Icons.local_shipping, color: color),
            ),
            for (var i = 0; i < stops.length; i++)
              Marker(
                point: stops[i],
                child: CircleAvatar(child: Text('${route.steps[i].step}')),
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
