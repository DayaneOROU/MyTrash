import 'json_utils.dart';
import 'user.dart';

// Contrairement à login, l'inscription n'envoie pas must_change_password à la racine.
class RegisterResponse {
  final String token;

  final String tokenType;

  final User user;

  const RegisterResponse({
    required this.token,
    required this.tokenType,
    required this.user,
  });

  factory RegisterResponse.fromJson(Map<String, dynamic> json) {
    return RegisterResponse(
      token: readString(json, 'token'),
      tokenType: readString(json, 'token_type'),
      user: readObject<User>(json, 'user', User.fromJson),
    );
  }

  @override
  String toString() => 'RegisterResponse(tokenType: $tokenType, user: $user)';
}
