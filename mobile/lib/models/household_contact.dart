import 'json_utils.dart';

class HouseholdContact {
  final String name;

  final String? phone;

  const HouseholdContact({required this.name, this.phone});

  factory HouseholdContact.fromJson(Map<String, dynamic> json) {
    return HouseholdContact(
      name: readString(json, 'name'),
      phone: readStringOrNull(json, 'phone'),
    );
  }

  @override
  String toString() => 'HouseholdContact(name: $name, phone: $phone)';
}
