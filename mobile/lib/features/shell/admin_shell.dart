import 'package:material_ui/material_ui.dart';

import '../admin/collectors/admin_collectors_screen.dart';
import '../admin/dashboard/admin_dashboard_screen.dart';
import '../admin/households/admin_households_screen.dart';
import '../admin/reports/admin_reports_screen.dart';
import '../profile/profile_screen.dart';
import 'tab_shell.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabShell(
      tabs: [
        ShellTab(Icons.dashboard, 'Tableau de bord', AdminDashboardScreen()),
        ShellTab(Icons.badge, 'Éboueurs', AdminCollectorsScreen()),
        ShellTab(Icons.house, 'Ménages', AdminHouseholdsScreen()),
        ShellTab(Icons.report, 'Signalements', AdminReportsScreen()),
        ShellTab(Icons.person, 'Profil', ProfileScreen()),
      ],
    );
  }
}