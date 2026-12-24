import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../collector/collector_home_screen.dart';
import '../collector/collector_profile_screen.dart';
import '../collector/collector_reports_screen.dart';
import '../map/collector_map_screen.dart';
import '../map/route_provider.dart';
import '../map/route_service.dart';
import 'tab_shell.dart';

class CollectorShell extends StatelessWidget {
  const CollectorShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => RouteProvider(
        RouteService(context.read<ApiClient>()),
      )..load(),
      child: const TabShell(
        floatingNavBar: true,
        tabs: [
          ShellTab(Icons.home, 'Accueil', CollectorHomeScreen()),
          ShellTab(Icons.delete_outline, 'Poubelles', CollectorReportsScreen()),
          ShellTab(Icons.map, 'Carte', CollectorMapScreen()),
          ShellTab(Icons.person, 'Profil', CollectorProfileScreen()),
        ],
      ),
    );
  }
}
