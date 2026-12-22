import 'package:material_ui/material_ui.dart';

import '../collector/collector_reports_screen.dart';
import '../collector/widgets/collector_profile_section.dart';
import '../map/collector_map_screen.dart';
import '../profile/profile_screen.dart';
import 'tab_shell.dart';

class CollectorShell extends StatelessWidget {
  const CollectorShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabShell(
      tabs: [
        ShellTab(Icons.route, 'Tournée', CollectorReportsScreen()),
        ShellTab(Icons.map, 'Carte', CollectorMapScreen()),
        ShellTab(
          Icons.person,
          'Profil',
          ProfileScreen(extraSections: [CollectorProfileSection()]),
        ),
      ],
    );
  }
}