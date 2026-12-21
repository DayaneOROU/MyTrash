import 'json_utils.dart';
import 'sector_ref.dart';

class HouseholdLocationResponse {
  final double latitude;

  final double longitude;

  final SectorRef? sector;

  const HouseholdLocationResponse({
    required this.latitude,
    required this.longitude,
    this.sector,
  });

  factory HouseholdLocationResponse.fromJson(Map<String, dynamic> json) {
    final rawSector = json['sector'];
    final sector =
        rawSector == null ? null : SectorRef.fromJson(asJsonObject(rawSector, 'sector'));
    return HouseholdLocationResponse(
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
      sector: sector,
    );
  }

  @override
  String toString() =>
      'HouseholdLocationResponse(lat: $latitude, lng: $longitude, sector: $sector)';
}
