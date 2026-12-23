import 'package:flutter/foundation.dart';

import '../../core/location/device_location.dart';
import '../../core/network/api_exception.dart';
import '../../core/state/load_state.dart';
import '../../models/route_response.dart';
import 'route_service.dart';

class RouteProvider extends ChangeNotifier {
  RouteProvider(this._service);
  final RouteService _service;

  LoadState state = LoadState.loading;
  RouteResponse? route;
  String? error;
  bool busy = false;
  bool _positionSent = false;
  bool _disposed = false;

  Future<void> load() async {
    if (busy) return;
    busy = true;
    if (route == null) state = LoadState.loading;
    _notify();

    try {
      final point = await currentPosition();
      if (point == null) {
        error = 'Activez la localisation et autorisez l’application.';
        state = LoadState.error;
      } else {
        await _sendOnce(point);
        route = await _service.route(point);
        state = LoadState.ready;
      }
    } on ApiException catch (e) {
      error = e.message;
      state = LoadState.error;
    } catch (_) {
      error = 'Une erreur inattendue est survenue.';
      state = LoadState.error;
    }
    busy = false;
    _notify();
  }

  Future<void> _sendOnce(GeoPoint point) async {
    if (_positionSent) return;
    try {
      await _service.sendLocation(point);
      _positionSent = true;
    } on ApiException catch (_) {}
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}