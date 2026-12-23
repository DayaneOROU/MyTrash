import '../../core/network/api_client.dart';

class ForgotPasswordService {
  ForgotPasswordService(this._api);
  final ApiClient _api;

  Future<String> requestCode(String email) async {
    final body = await _api.post(
      '/auth/forgot-password',
      data: {'email': email},
    ) as Map<String, dynamic>;
    return (body['message'] as String?) ??
        'Si un compte actif correspond à cette adresse, un code vient d’être envoyé.';
  }

  Future<String> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    final body = await _api.post(
      '/auth/reset-password',
      data: {
        'email': email,
        'code': code,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    ) as Map<String, dynamic>;
    return (body['message'] as String?) ?? 'Mot de passe réinitialisé.';
  }
}
