import 'json_utils.dart';
import 'route_start.dart';
import 'route_step.dart';

class RouteResponse {
  final RouteStart start;

  final List<RouteStep> steps;

  final int count;

  final int totalM;

  const RouteResponse({
    required this.start,
    required this.steps,
    required this.count,
    required this.totalM,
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
    );
  }

  double get totalKm => totalM / 1000;

  @override
  String toString() =>
      'RouteResponse(count: $count, totalM: $totalM, start: $start)';
}
