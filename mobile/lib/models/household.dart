import 'json_utils.dart';
import 'sector_ref.dart';

class Household {
  final int id;

  final String name;

  final String email;

  final String? phone;

  final String? addressNote;

  final double? latitude;

  final double? longitude;

  final bool isActive;

  final SectorRef? sector;

  final int pendingReportsCount;

  final DateTime? createdAt;

  // Envoyés par la vue détail seulement, absents de la liste (API.md §9.9).
  final int? reportsCount;

  final DateTime? lastLoginAt;

  const Household({
    required this.id,
    required this.name,
    required this.email,
    required this.isActive,
    required this.pendingReportsCount,
    this.phone,
    this.addressNote,
    this.latitude,
    this.longitude,
    this.sector,
    this.createdAt,
    this.reportsCount,
    this.lastLoginAt,
  });

  factory Household.fromJson(Map<String, dynamic> json) {
    final rawSector = json['sector'];
    final sector =
        rawSector == null ? null : SectorRef.fromJson(asJsonObject(rawSector, 'sector'));
    return Household(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
      email: readString(json, 'email'),
      phone: readStringOrNull(json, 'phone'),
      addressNote: readStringOrNull(json, 'address_note'),
      latitude: readDoubleOrNull(json, 'latitude'),
      longitude: readDoubleOrNull(json, 'longitude'),
      isActive: readBool(json, 'is_active'),
      sector: sector,
      pendingReportsCount: readInt(json, 'pending_reports_count'),
      createdAt: readDateTimeOrNull(json, 'created_at'),
      reportsCount: readIntOrNull(json, 'reports_count'),
      lastLoginAt: readDateTimeOrNull(json, 'last_login_at'),
    );
  }

  bool get hasLocation => latitude != null && longitude != null;

  @override
  String toString() =>
      'Household(id: $id, name: $name, pendingReportsCount: $pendingReportsCount)';
}
