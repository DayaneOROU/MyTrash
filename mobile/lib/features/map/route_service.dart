import '../../core/location/device_location.dart';
import '../../core/network/api_client.dart';
import '../../models/route_response.dart';

class RouteService {
  RouteService(this._api);
  final ApiClient _api;

  Future<RouteResponse> route(GeoPoint point) async {
    final body = await _api.get(
      '/collector/route',
      query: {'latitude': point.latitude, 'longitude': point.longitude},
    ) as Map<String, dynamic>;
    return RouteResponse.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> sendLocation(GeoPoint point) => _api.post(
    '/collector/location',
    data: {'latitude': point.latitude, 'longitude': point.longitude},
  );
}