import 'json_utils.dart';

class HouseholdSummary {
  final int id;

  final String name;

  final String email;

  final String? phone;

  const HouseholdSummary({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
  });

  factory HouseholdSummary.fromJson(Map<String, dynamic> json) {
    return HouseholdSummary(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
      email: readString(json, 'email'),
      phone: readStringOrNull(json, 'phone'),
    );
  }

  @override
  String toString() =>
      'HouseholdSummary(id: $id, name: $name, email: $email, phone: $phone)';
}
