import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/profile_row.dart';
import '../../providers/auth_provider.dart';
import '../profile/change_password_screen.dart';
import '../profile/edit_profile_screen.dart';
import 'sector_change_screen.dart';

class CollectorProfileScreen extends StatelessWidget {
  const CollectorProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Aucun profil disponible.')),
      );
    }

    final phone =
        user.phone?.isNotEmpty == true ? user.phone! : 'Non renseigné';
    final sector = user.sector;
    final sectorLabel =
        sector == null ? 'Non défini' : '${sector.name} (${sector.code})';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
          children: [
            Text(
              user.role.label,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              user.name,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 20),
            ProfileRow(
              icon: Icons.map_outlined,
              title: 'Secteur',
              subtitle: sectorLabel,
              trailing: const _ChangeChip(),
              onTap: () => _openSectorChange(context),
            ),
            const SizedBox(height: 14),
            ProfileRow(
              icon: Icons.email_outlined,
              title: 'E-mail',
              subtitle: user.email,
            ),
            const SizedBox(height: 14),
            ProfileRow(
              icon: Icons.phone_outlined,
              title: 'Téléphone',
              subtitle: phone,
            ),
            const SizedBox(height: 14),
            ProfileRow(
              icon: Icons.edit_outlined,
              title: 'Modifier mon profil',
              subtitle: 'Nom et contact',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EditProfileScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            ProfileRow(
              icon: Icons.lock_outline,
              title: 'Mot de passe',
              subtitle: 'Le changer',
              onTap: () => _changePassword(context),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.danger,
                  textStyle: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () => _confirmLogout(context),
                child: const Text('Se déconnecter'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSectorChange(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SectorChangeScreen()),
    );
  }

  Future<void> _changePassword(BuildContext context) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const ChangePasswordScreen()),
    );
    if (changed == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Mot de passe mis à jour.')));
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text('Voulez-vous vraiment fermer votre session ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (shouldLogout == true && context.mounted) {
      await context.read<AuthProvider>().logout();
    }
  }
}

class _ChangeChip extends StatelessWidget {
  const _ChangeChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Changer',
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}
