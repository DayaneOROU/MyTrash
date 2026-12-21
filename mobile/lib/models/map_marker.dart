import 'json_utils.dart';
import 'map_marker_color.dart';
import 'sector_ref.dart';

class MapMarker {
  final int id;

  final String name;

  final double latitude;

  final double longitude;

  final SectorRef? sector;

  // Miroir de hasPendingReport, jamais incohérent côté serveur.
  final MapMarkerColor color;

  final bool hasPendingReport;

  const MapMarker({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.color,
    required this.hasPendingReport,
    this.sector,
  });

  factory MapMarker.fromJson(Map<String, dynamic> json) {
    final rawSector = json['sector'];
    final sector =
        rawSector == null ? null : SectorRef.fromJson(asJsonObject(rawSector, 'sector'));
    return MapMarker(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
      sector: sector,
      color: MapMarkerColor.fromApi(readString(json, 'color')),
      hasPendingReport: readBool(json, 'has_pending_report'),
    );
  }

  List<double> get latLng => <double>[latitude, longitude];

  @override
  String toString() =>
      'MapMarker(id: $id, name: $name, color: ${color.apiValue}, '
      'hasPendingReport: $hasPendingReport)';
}
