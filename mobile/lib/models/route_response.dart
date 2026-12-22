import 'json_utils.dart';
import 'route_start.dart';
import 'route_step.dart';

class RouteResponse {
  final RouteStart start;

  final List<RouteStep> steps;

  final int count;

  final int totalM;

  // Tracé routier : liste de positions [latitude, longitude] (convention Leaflet).
  final List<List<double>> geometry;

  // « road » (tracé openrouteservice) ou « approximate » (segments droits).
  final String mode;

  const RouteResponse({
    required this.start,
    required this.steps,
    required this.count,
    required this.totalM,
    required this.geometry,
    required this.mode,
  });

  factory RouteResponse.fromJson(Map<String, dynamic> json) {
    final start = readObject<RouteStart>(json, 'start', RouteStart.fromJson);
    final steps = readList(json, 'steps')
        .map<RouteStep>((item) => RouteStep.fromJson(asJsonObject(item, 'steps[]')))
        .toList();
    return RouteResponse(
      start: start,
      steps: steps,
      count: readInt(json, 'count'),
      totalM: readInt(json, 'total_m'),
      geometry: _readGeometry(json),
      mode: readString(json, 'mode'),
    );
  }

  double get totalKm => totalM / 1000;

  @override
  String toString() =>
      'RouteResponse(count: $count, totalM: $totalM, mode: $mode, '
      'geometry: ${geometry.length} points, start: $start)';

  static List<List<double>> _readGeometry(Map<String, dynamic> json) {
    final positions = readList(json, 'geometry');
    final points = <List<double>>[];

    for (var index = 0; index < positions.length; index++) {
      final position = positions[index];
      if (position is! List || position.length < 2) {
        throw ModelFormatException(
          'geometry[$index] : position [latitude, longitude] attendue, '
          'reçu ${position.runtimeType}.',
        );
      }
      points.add(<double>[
        _readCoordinate(position[0], 'latitude', index),
        _readCoordinate(position[1], 'longitude', index),
      ]);
    }

    return points;
  }

  static double _readCoordinate(Object? value, String name, int index) {
    if (value is num) {
      return value.toDouble();
    }
    throw ModelFormatException(
      'geometry[$index] : $name numérique attendue, reçu ${value.runtimeType}.',
    );
  }
}
