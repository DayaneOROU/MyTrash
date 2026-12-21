import 'json_utils.dart';
import 'sector_boundary.dart';

// /api/sector ne renvoie que ces 4 champs : plus pauvre que Sector (API.md §9.11).
class CurrentSector {
  final int id;

  final String name;

  final String code;

  final SectorBoundary? boundary;

  const CurrentSector({
    required this.id,
    required this.name,
    required this.code,
    this.boundary,
  });

  factory CurrentSector.fromJson(Map<String, dynamic> json) {
    final id = readInt(json, 'id');
    final name = readString(json, 'name');
    final code = readString(json, 'code');
    final rawBoundary = json['boundary'];
    final boundary =
        rawBoundary == null ? null : SectorBoundary.fromJson(asJsonObject(rawBoundary, 'boundary'));
    return CurrentSector(id: id, name: name, code: code, boundary: boundary);
  }

  @override
  String toString() =>
      'CurrentSector(id: $id, name: $name, code: $code, boundary: $boundary)';
}
