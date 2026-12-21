import 'json_utils.dart';
import 'sector_ref.dart';
import 'user_role.dart';

class AdminUser {
  final int id;

  final String name;

  final String email;

  final String? phone;

  final UserRole role;

  final SectorRef? sector;

  final bool isActive;

  final bool mustChangePassword;

  final String? createdBy;

  final DateTime? lastLoginAt;

  final DateTime? createdAt;

  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    required this.mustChangePassword,
    this.phone,
    this.sector,
    this.createdBy,
    this.lastLoginAt,
    this.createdAt,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    final role = UserRole.fromApi(readString(json, 'role'));
    final rawSector = json['sector'];
    final sector =
        rawSector == null ? null : SectorRef.fromJson(asJsonObject(rawSector, 'sector'));
    return AdminUser(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
      email: readString(json, 'email'),
      phone: readStringOrNull(json, 'phone'),
      role: role,
      sector: sector,
      isActive: readBool(json, 'is_active'),
      mustChangePassword: readBool(json, 'must_change_password'),
      createdBy: readStringOrNull(json, 'created_by'),
      lastLoginAt: readDateTimeOrNull(json, 'last_login_at'),
      createdAt: readDateTimeOrNull(json, 'created_at'),
    );
  }

  @override
  String toString() =>
      'AdminUser(id: $id, name: $name, role: ${role.apiValue}, isActive: $isActive)';
}
