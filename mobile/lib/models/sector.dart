import 'json_utils.dart';
import 'sector_boundary.dart';

class Sector {
  final int id;

  final String name;

  final String code;

  final String? description;

  final SectorBoundary? boundary;

  final int usersCount;

  final int reportsCount;

  final DateTime? createdAt;

  const Sector({
    required this.id,
    required this.name,
    required this.code,
    required this.usersCount,
    required this.reportsCount,
    this.description,
    this.boundary,
    this.createdAt,
  });

  factory Sector.fromJson(Map<String, dynamic> json) {
    final rawBoundary = json['boundary'];
    final boundary = rawBoundary == null
        ? null
        : SectorBoundary.fromJson(asJsonObject(rawBoundary, 'boundary'));
    return Sector(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
      code: readString(json, 'code'),
      description: readStringOrNull(json, 'description'),
      boundary: boundary,
      usersCount: readInt(json, 'users_count'),
      reportsCount: readInt(json, 'reports_count'),
      createdAt: readDateTimeOrNull(json, 'created_at'),
    );
  }

  @override
  String toString() =>
      'Sector(id: $id, name: $name, code: $code, usersCount: $usersCount, '
      'reportsCount: $reportsCount)';
}
