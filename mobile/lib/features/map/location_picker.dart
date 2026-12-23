import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/location/device_location.dart';
import 'map_constants.dart';

Future<GeoPoint?> pickLocation(BuildContext context, {GeoPoint? initial}) {
  return Navigator.of(context).push<GeoPoint>(
    MaterialPageRoute(builder: (_) => _LocationPickerScreen(initial)),
  );
}

class _LocationPickerScreen extends StatefulWidget {
  final GeoPoint? initial;

  const _LocationPickerScreen(this.initial);

  @override
  State<_LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<_LocationPickerScreen> {
  static const _cotonou = LatLng(6.3703, 2.3912);

  final _map = MapController();
  LatLng? _center;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final point = widget.initial ?? await currentPosition();
    if (!mounted) return;
    setState(() {
      _center = point == null
          ? _cotonou
          : LatLng(point.latitude, point.longitude);
    });
  }

  Future<void> _recenter() async {
    final point = await currentPosition();
    if (!mounted) return;
    if (point == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Localisation indisponible.')),
      );
      return;
    }
    final target = LatLng(point.latitude, point.longitude);
    _center = target;
    _map.move(target, 17);
  }

  void _validate() {
    final center = _center!;
    Navigator.of(
      context,
    ).pop<GeoPoint>((latitude: center.latitude, longitude: center.longitude));
  }

  @override
  Widget build(BuildContext context) {
    final center = _center;

    return Scaffold(
      appBar: AppBar(title: const Text('Choisir la position')),
      body: center == null
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              fit: StackFit.expand,
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 17,
                    onPositionChanged: (camera, _) => _center = camera.center,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: osmUserAgentPackageName,
                    ),
                    SimpleAttributionLayer(
                      builder: (_) => const Text('OpenStreetMap contributors'),
                    ),
                  ],
                ),
                IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 48),
                      child: Icon(
                        Icons.location_pin,
                        size: 48,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: center == null
          ? null
          : FloatingActionButton(
              onPressed: _recenter,
              child: const Icon(Icons.my_location),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: center == null ? null : _validate,
            child: const Text('Valider'),
          ),
        ),
      ),
    );
  }
}
