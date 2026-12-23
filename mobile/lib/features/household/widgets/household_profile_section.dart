import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../household_location_screen.dart';

class HouseholdProfileSection extends StatelessWidget {
  const HouseholdProfileSection({super.key});

  String _coordinates(double? latitude, double? longitude) {
    if (latitude == null || longitude == null) return 'Non définie';
    return '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final note = user?.addressNote;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mon domicile',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _ProfileInfo(
              label: 'Secteur',
              value: user?.sector?.name ?? 'Non défini',
            ),
            _ProfileInfo(
              label: 'Repère',
              value: note == null || note.trim().isEmpty
                  ? 'Non renseigné'
                  : note,
            ),
            _ProfileInfo(
              label: 'Position',
              value: _coordinates(user?.latitude, user?.longitude),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HouseholdLocationScreen(),
                  ),
                ),
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: const Text('Changer de domicile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileInfo extends StatelessWidget {
  const _ProfileInfo({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
