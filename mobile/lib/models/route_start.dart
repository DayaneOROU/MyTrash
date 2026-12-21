import 'json_utils.dart';

class RouteStart {
  final double latitude;

  final double longitude;

  const RouteStart({required this.latitude, required this.longitude});

  factory RouteStart.fromJson(Map<String, dynamic> json) {
    return RouteStart(
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
    );
  }

  @override
  String toString() => 'RouteStart(lat: $latitude, lng: $longitude)';
}
