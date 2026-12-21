import 'json_utils.dart';
import 'sector_ref.dart';
import 'user_role.dart';

class User {
  final int id;

  final String name;

  final String email;

  final String? phone;

  final UserRole role;

  final SectorRef? sector;

  final double? latitude;

  final double? longitude;

  final String? addressNote;

  final bool isActive;

  final bool mustChangePassword;

  final DateTime? lastLoginAt;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    required this.mustChangePassword,
    this.phone,
    this.sector,
    this.latitude,
    this.longitude,
    this.addressNote,
    this.lastLoginAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final role = UserRole.fromApi(readString(json, 'role'));
    final rawSector = json['sector'];
    final sector =
        rawSector == null ? null : SectorRef.fromJson(asJsonObject(rawSector, 'sector'));
    return User(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
      email: readString(json, 'email'),
      phone: readStringOrNull(json, 'phone'),
      role: role,
      sector: sector,
      latitude: readDoubleOrNull(json, 'latitude'),
      longitude: readDoubleOrNull(json, 'longitude'),
      addressNote: readStringOrNull(json, 'address_note'),
      isActive: readBool(json, 'is_active'),
      mustChangePassword: readBool(json, 'must_change_password'),
      lastLoginAt: readDateTimeOrNull(json, 'last_login_at'),
    );
  }

  bool get isAdmin => role == UserRole.superAdmin || role == UserRole.sectorAdmin;

  @override
  String toString() =>
      'User(id: $id, name: $name, email: $email, role: ${role.apiValue})';
}
