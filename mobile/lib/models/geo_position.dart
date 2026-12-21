import 'json_utils.dart';

// GeoJSON impose [longitude, latitude] : l'inverse de Leaflet.
class GeoPosition {
  final double longitude;

  final double latitude;

  const GeoPosition({required this.longitude, required this.latitude});

  factory GeoPosition.fromJson(Object? value) {
    if (value is List && value.length >= 2) {
      return GeoPosition(
        longitude: _readCoordinate(value[0], 'longitude'),
        latitude: _readCoordinate(value[1], 'latitude'),
      );
    }
    throw ModelFormatException(
      'GeoPosition : tableau [longitude, latitude] attendu, reçu $value.',
    );
  }

  List<double> toJson() => <double>[longitude, latitude];

  static double _readCoordinate(Object? value, String name) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      final parsed = double.tryParse(value);
      if (parsed != null) {
        return parsed;
      }
    }
    throw ModelFormatException(
      'GeoPosition : $name numérique attendue, reçu $value.',
    );
  }

  @override
  String toString() => 'GeoPosition(lng: $longitude, lat: $latitude)';
}
