import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/network/token_storage.dart';
import '../models/user.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';

enum AuthStatus { loading, signedOut, signedIn, offline }

class AuthProvider extends ChangeNotifier {
  final AuthService _service;
  final TokenStorage _storage;

  AuthStatus status = AuthStatus.loading;
  User? user;
  String? error;
  ApiException? failure;
  bool busy = false;

  AuthProvider(this._service, this._storage, ApiClient api) {
    api.onUnauthorized = _expire;
  }

  Future<void> restore() async {
    status = AuthStatus.loading;
    error = null;
    notifyListeners();

    try {
      if (await _storage.read() == null) {
        status = AuthStatus.signedOut;
      } else {
        await _accept(await _service.me());
      }
    } on ApiException catch (e) {
      error = e.message;
      if (e.isUnauthorized || e.isForbidden) {
        await _storage.clear();
        status = AuthStatus.signedOut;
      } else {
        status = AuthStatus.offline;
      }
    } catch (_) {
      error = 'Une erreur inattendue est survenue.';
      status = AuthStatus.offline;
    }
    notifyListeners();
  }

  Future<void> refreshUser() async {
    try {
      user = await _service.me();
      notifyListeners();
    } on ApiException catch (_) {}
  }

  Future<void> login(String email, String password) => _run(() async {
    final auth = await _service.login(email, password);
    await _accept(auth.user);
  });

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required double latitude,
    required double longitude,
    String? phone,
    String? addressNote,
  }) => _run(() async {
    final result = await _service.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      latitude: latitude,
      longitude: longitude,
      phone: phone,
      addressNote: addressNote,
    );
    await _accept(result.user);
  });

  Future<void> changePassword(
    String current,
    String password,
    String confirmation,
  ) => _run(() async {
    user = await _service.changePassword(current, password, confirmation);
  });

  Future<void> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    failure = null;
    notifyListeners();

    try {
      await action();
    } on ApiException catch (e) {
      error = e.message;
      failure = e;
    } catch (_) {
      error = 'Une erreur inattendue est survenue.';
    }
    busy = false;
    notifyListeners();
  }

  void clearError() {
    error = null;
    failure = null;
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _service.logout();
    } on ApiException catch (_) {}
    _expire();
  }

  Future<void> _accept(User account) async {
    if (account.role == UserRole.superAdmin) {
      await logout();
      error = 'Le super admin se connecte uniquement sur le web.';
      return;
    }
    user = account;
    status = AuthStatus.signedIn;
  }

  void _expire() {
    user = null;
    status = AuthStatus.signedOut;
    notifyListeners();
  }
}
