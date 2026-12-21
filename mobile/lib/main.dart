import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/network/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'services/auth_service.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        Provider<TokenStorage>(create: (_) => TokenStorage()),
        Provider<ApiClient>(
          create: (context) => ApiClient(context.read<TokenStorage>()),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) {
            final api = context.read<ApiClient>();
            final storage = context.read<TokenStorage>();
            return AuthProvider(AuthService(api, storage), storage, api)
              ..restore();
          },
        ),
      ],
      child: const MyTrashApp(),
    ),
  );
}

class MyTrashApp extends StatelessWidget {
  const MyTrashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Trash',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthTestScreen(),
    );
  }
}

// Écran provisoire, à remplacer par les vrais écrans.
class AuthTestScreen extends StatelessWidget {
  const AuthTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('État : ${auth.status.name}'),
            if (auth.user != null) Text(auth.user!.name),
            if (auth.error != null) Text(auth.error!),
            const SizedBox(height: 16),
            switch (auth.status) {
              AuthStatus.loading => const CircularProgressIndicator(),
              AuthStatus.signedOut => FilledButton(
                  onPressed: auth.busy
                      ? null
                      : () => auth.login('eboueur1@example.test', 'ChangeMe-123'),
                  child: const Text('Tester la connexion'),
                ),
              AuthStatus.signedIn => FilledButton(
                  onPressed: auth.logout,
                  child: const Text('Se déconnecter'),
                ),
              AuthStatus.offline => FilledButton(
                  onPressed: auth.restore,
                  child: const Text('Réessayer'),
                ),
            },
          ],
        ),
      ),
    );
  }
}