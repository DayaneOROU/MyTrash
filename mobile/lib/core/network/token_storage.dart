import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // Stockage chiffré

// Classe qui sauvegarde, lit et supprime le token Sanctum
class TokenStorage {
  // Coffre-fort sécurisé du téléphone (Keystore sur Android)
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  // Clé sous laquelle le token est rangé
  static const String _key = 'auth_token';

  // Enregistre le token reçu à la connexion
  Future<void> save(String token) => _storage.write(key: _key, value: token);

  // Lit le token (null s'il n'y en a pas)
  Future<String?> read() => _storage.read(key: _key);

  // Supprime le token (déconnexion)
  Future<void> clear() => _storage.delete(key: _key);
}