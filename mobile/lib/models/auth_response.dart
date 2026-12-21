import 'json_utils.dart';
import 'user.dart';

class AuthResponse {
  final String token;

  final String tokenType;

  final User user;

  final bool mustChangePassword;

  const AuthResponse({
    required this.token,
    required this.tokenType,
    required this.user,
    required this.mustChangePassword,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      token: readString(json, 'token'),
      tokenType: readString(json, 'token_type'),
      user: readObject<User>(json, 'user', User.fromJson),
      mustChangePassword: readBool(json, 'must_change_password'),
    );
  }

  @override
  String toString() =>
      'AuthResponse(tokenType: $tokenType, user: $user, '
      'mustChangePassword: $mustChangePassword)';
}
