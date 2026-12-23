import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

class DeviceTokenService {
  DeviceTokenService(this._api);
  final ApiClient _api;

  String? _currentPlatform() {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => null,
    };
  }

  Future<void> register(String token) async {
    final platform = _currentPlatform();
    if (platform == null || token.trim().isEmpty) return;

    try {
      await _api.post(
        '/device-tokens',
        data: {'token': token, 'platform': platform},
      );
    } on ApiException catch (_) {}
  }

  Future<void> unregister(String token) async {
    if (token.trim().isEmpty) return;

    try {
      await _api.delete('/device-tokens/${Uri.encodeComponent(token)}');
    } on ApiException catch (_) {}
  }
}
