import '../models/register_response.dart';
import '../core/network/api_client.dart';
import '../core/network/token_storage.dart';
import '../models/auth_response.dart';
import '../models/json_utils.dart';
import '../models/user.dart';

class AuthService {
  final ApiClient _api;
  final TokenStorage _storage;

  AuthService(this._api, this._storage);

  Future<AuthResponse> login(String email, String password) async {
    final data = await _api.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final auth = AuthResponse.fromJson(data as Map<String, dynamic>);
    await _storage.save(auth.token);
    return auth;
  }

  Future<User> me() async {
    final data = await _api.get('/auth/me');
    return readObject<User>(
      data as Map<String, dynamic>,
      'user',
      User.fromJson,
    );
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } finally {
      await _storage.clear();
    }
  }

  Future<RegisterResponse> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required double latitude,
    required double longitude,
    String? phone,
    String? addressNote,
  }) async {
    final data = await _api.post(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'latitude': latitude,
        'longitude': longitude,
        'phone': ?phone,
        'address_note': ?addressNote,
      },
    );
    final result = RegisterResponse.fromJson(data as Map<String, dynamic>);
    await _storage.save(result.token);
    return result;
  }

  Future<User> changePassword(
    String current,
    String password,
    String confirmation,
  ) async {
    final data = await _api.post(
      '/auth/change-password',
      data: {
        'current_password': current,
        'password': password,
        'password_confirmation': confirmation,
      },
    );
    return readObject<User>(
      data as Map<String, dynamic>,
      'user',
      User.fromJson,
    );
  }
}
