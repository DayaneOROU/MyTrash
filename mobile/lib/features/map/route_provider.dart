import 'dart:async';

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
  String? refreshError;
  bool busy = false;
  bool _positionSent = false;
  bool _disposed = false;

  Future<void> load() async {
    if (busy) return;
    busy = true;
    error = null;
    refreshError = null;
    if (route == null) state = LoadState.loading;
    _notify();

    try {
      final point = await currentPosition();
      if (point == null) {
        _setFailure('Activez la localisation et autorisez l’application.');
      } else {
        _sendOnce(point);
        route = await _service.route(point);
        state = LoadState.ready;
      }
    } on ApiException catch (e) {
      _setFailure(e.message);
    } catch (_) {
      _setFailure('Une erreur inattendue est survenue.');
    }
    busy = false;
    _notify();
  }

  void clearRefreshError() {
    refreshError = null;
  }

  void _setFailure(String message) {
    if (route == null) {
      error = message;
      state = LoadState.error;
    } else {
      refreshError = message;
    }
  }

  void _sendOnce(GeoPoint point) {
    if (_positionSent) return;
    _positionSent = true;
    unawaited(_postLocation(point));
  }

  Future<void> _postLocation(GeoPoint point) async {
    try {
      await _service.sendLocation(point);
    } catch (_) {
      _positionSent = false;
    }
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
