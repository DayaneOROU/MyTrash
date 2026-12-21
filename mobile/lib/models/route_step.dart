import 'household_contact.dart';
import 'json_utils.dart';

class RouteStep {
  final int step;

  final int id;

  final HouseholdContact? household;

  final double latitude;

  final double longitude;

  final int distanceFromPreviousM;

  final DateTime? createdAt;

  const RouteStep({
    required this.step,
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.distanceFromPreviousM,
    this.household,
    this.createdAt,
  });

  factory RouteStep.fromJson(Map<String, dynamic> json) {
    final rawHousehold = json['household'];
    final household = rawHousehold == null
        ? null
        : HouseholdContact.fromJson(asJsonObject(rawHousehold, 'household'));
    return RouteStep(
      step: readInt(json, 'step'),
      id: readInt(json, 'id'),
      household: household,
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
      distanceFromPreviousM: readInt(json, 'distance_from_previous_m'),
      createdAt: readDateTimeOrNull(json, 'created_at'),
    );
  }

  @override
  String toString() =>
      'RouteStep(step: $step, id: $id, household: $household, '
      'distanceFromPreviousM: $distanceFromPreviousM)';
}
