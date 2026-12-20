import 'package:flutter/material.dart'; // Widgets Flutter
import 'package:provider/provider.dart'; // Injection des services
import 'core/theme/app_theme.dart'; // Notre thème vert
import 'core/network/token_storage.dart'; // Stockage du token
import 'core/network/api_client.dart'; // Client HTTP

// Point d'entrée : la première fonction exécutée au lancement
void main() {
  runApp(
    // MultiProvider met les services à disposition de toute l'application
    MultiProvider(
      providers: [
        // Un seul TokenStorage pour toute l'app
        Provider<TokenStorage>(create: (_) => TokenStorage()),
        // ApiClient reçoit le TokenStorage créé juste au-dessus
        ProxyProvider<TokenStorage, ApiClient>(
          update: (_, storage, __) => ApiClient(storage),
        ),
      ],
      child: const MyTrashApp(), // Application racine
    ),
  );
}

// Widget racine de l'application
class MyTrashApp extends StatelessWidget {
  const MyTrashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Trash', // Nom affiché
      debugShowCheckedModeBanner: false, // Retire le bandeau "DEBUG"
      theme: AppTheme.light, // Applique le thème défini plus haut
      // Écran temporaire pour vérifier que tout fonctionne
      home: const Scaffold(
        body: Center(child: Text('My Trash — socle OK')),
      ),
    );
  }
}