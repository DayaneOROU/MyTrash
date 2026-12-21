import 'household_contact.dart';
import 'json_utils.dart';

class ReportCollectorView {
  final int id;

  final HouseholdContact? household;

  final double latitude;

  final double longitude;

  final int? distanceM;

  // L'API nomme ici created_at ce que la base appelle reported_at.
  final DateTime? createdAt;

  const ReportCollectorView({
    required this.id,
    required this.latitude,
    required this.longitude,
    this.household,
    this.distanceM,
    this.createdAt,
  });

  factory ReportCollectorView.fromJson(Map<String, dynamic> json) {
    final rawHousehold = json['household'];
    final household = rawHousehold == null
        ? null
        : HouseholdContact.fromJson(asJsonObject(rawHousehold, 'household'));
    return ReportCollectorView(
      id: readInt(json, 'id'),
      household: household,
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
      distanceM: readIntOrNull(json, 'distance_m'),
      createdAt: readDateTimeOrNull(json, 'created_at'),
    );
  }

  bool get hasDistance => distanceM != null;

  @override
  String toString() =>
      'ReportCollectorView(id: $id, household: $household, distanceM: $distanceM)';
}
