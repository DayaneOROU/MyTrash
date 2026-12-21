import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/network/token_storage.dart';
import 'core/network/api_client.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        Provider<TokenStorage>(create: (_) => TokenStorage()),
        ProxyProvider<TokenStorage, ApiClient>(
          update: (_, storage, _) => ApiClient(storage),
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
      home: const Scaffold(
        body: Center(child: Text('My Trash — socle OK')),
      ),
    );
  }
}
