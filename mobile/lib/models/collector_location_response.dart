import 'json_utils.dart';

class CollectorLocationResponse {
  final double latitude;

  final double longitude;

  final int expiresInMinutes;

  const CollectorLocationResponse({
    required this.latitude,
    required this.longitude,
    required this.expiresInMinutes,
  });

  factory CollectorLocationResponse.fromJson(Map<String, dynamic> json) {
    return CollectorLocationResponse(
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
      expiresInMinutes: readInt(json, 'expires_in_minutes'),
    );
  }

  @override
  String toString() =>
      'CollectorLocationResponse(lat: $latitude, lng: $longitude, '
      'expiresInMinutes: $expiresInMinutes)';
}
