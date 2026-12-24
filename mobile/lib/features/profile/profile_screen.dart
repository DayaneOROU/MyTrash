import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.extraSections = const [],
    this.showRole = true,
    this.showSector = true,
  });

  final List<Widget> extraSections;
  final bool showRole;
  final bool showSector;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Aucun profil disponible.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _ProfileHeader(user: user, showRole: showRole),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _ProfileInfoRow(
                  icon: Icons.email_outlined,
                  label: 'E-mail',
                  value: user.email,
                ),
                _ProfileInfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: user.phone?.isNotEmpty == true
                      ? user.phone!
                      : 'Non renseigné',
                ),
                if (showRole)
                  _ProfileInfoRow(
                    icon: Icons.badge_outlined,
                    label: 'Rôle',
                    value: user.role.label,
                  ),
                if (showSector)
                  _ProfileInfoRow(
                    icon: Icons.map_outlined,
                    label: 'Secteur',
                    value: user.sector?.name ?? 'Non défini',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...extraSections,
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const EditProfileScreen(),
              ),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Modifier mon profil'),
          ),
          OutlinedButton.icon(
            onPressed: () => _changePassword(context),
            icon: const Icon(Icons.lock_outline),
            label: const Text('Changer mon mot de passe'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Se déconnecter'),
          ),
        ],
      ),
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

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.showRole});

  final User user;
  final bool showRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.substring(0, 1).toUpperCase())
        .join();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              child: Text(
                initials.isEmpty ? '?' : initials,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name, style: theme.textTheme.titleLarge),
                  if (showRole) ...[
                    const SizedBox(height: 4),
                    Text(
                      user.role.label,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primary),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
