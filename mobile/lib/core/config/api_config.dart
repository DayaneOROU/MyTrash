import 'package:flutter/foundation.dart'; // Fournit kIsWeb et defaultTargetPlatform

// Configuration de l'API, adaptée automatiquement à la plateforme
class ApiConfig {
  // Adresse imposée au lancement avec --dart-define=API_BASE_URL=http://...
  // (chaîne vide si on ne la fournit pas)
  static const String _override = String.fromEnvironment('API_BASE_URL');

  // Calcule l'adresse de base de l'API selon l'endroit où tourne l'app
  static String get baseUrl {
    // 1. Si une adresse est imposée en ligne de commande, elle gagne toujours
    if (_override.isNotEmpty) return _override;

    // 2. Navigateur (Chrome, Edge) : le PC s'appelle "localhost"
    if (kIsWeb) return 'http://localhost:8000/api';

    // 3. Émulateur Android : 10.0.2.2 désigne le PC hôte
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }

    // 4. Simulateur iOS, Windows, macOS, Linux : localhost
    return 'http://localhost:8000/api';
  }
}