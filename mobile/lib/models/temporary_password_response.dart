import 'admin_user.dart';
import 'json_utils.dart';

class TemporaryPasswordResponse {
  final AdminUser user;

  final String temporaryPassword;

  const TemporaryPasswordResponse({
    required this.user,
    required this.temporaryPassword,
  });

  factory TemporaryPasswordResponse.fromJson(Map<String, dynamic> json) {
    return TemporaryPasswordResponse(
      user: readObject<AdminUser>(json, 'user', AdminUser.fromJson),
      temporaryPassword: readString(json, 'temporary_password'),
    );
  }

  @override
  String toString() =>
      'TemporaryPasswordResponse(user: $user, temporaryPassword: ***)';
}
