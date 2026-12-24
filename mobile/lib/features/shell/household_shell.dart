import 'package:material_ui/material_ui.dart';

import '../household/household_history_screen.dart';
import '../household/household_home_screen.dart';
import '../household/household_profile_screen.dart';
import 'tab_shell.dart';

class HouseholdShell extends StatelessWidget {
  const HouseholdShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabShell(
      floatingNavBar: true,
      tabs: [
        ShellTab(Icons.home, 'Accueil', HouseholdHomeScreen()),
        ShellTab(Icons.history, 'Historique', HouseholdHistoryScreen()),
        ShellTab(Icons.person, 'Profil', HouseholdProfileScreen()),
      ],
    );
  }
}