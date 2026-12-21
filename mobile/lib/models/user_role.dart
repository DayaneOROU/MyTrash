import 'json_utils.dart';

enum UserRole {
  superAdmin('super_admin'),

  sectorAdmin('sector_admin'),

  collector('collector'),

  household('household');

  final String apiValue;

  const UserRole(this.apiValue);

  String get label {
    switch (this) {
      case UserRole.superAdmin:
        return 'Super administrateur';
      case UserRole.sectorAdmin:
        return 'Administrateur de secteur';
      case UserRole.collector:
        return 'Éboueur';
      case UserRole.household:
        return 'Ménage';
    }
  }

  static UserRole fromApi(String value) {
    for (final role in UserRole.values) {
      if (role.apiValue == value) {
        return role;
      }
    }
    throw UnknownEnumValueException('UserRole', value);
  }
}
