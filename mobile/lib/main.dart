import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'features/profile/change_password_screen.dart';
import 'features/shell/admin_shell.dart';
import 'features/shell/collector_shell.dart';
import 'features/shell/household_shell.dart';
import 'models/user.dart';
import 'models/user_role.dart';
import 'core/network/api_client.dart';
import 'core/network/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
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
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return switch (auth.status) {
      AuthStatus.loading => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.signedIn => _home(auth.user!),
      AuthStatus.offline => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(auth.error ?? 'Serveur injoignable'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: auth.restore,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      ),
    };
  }

  Widget _home(User user) {
    if (user.mustChangePassword) {
      return const ChangePasswordScreen(forced: true);
    }

    return switch (user.role) {
      UserRole.household => const HouseholdShell(),
      UserRole.collector => const CollectorShell(),
      UserRole.sectorAdmin => const AdminShell(),
      UserRole.superAdmin => const LoginScreen(),
    };
  }
}