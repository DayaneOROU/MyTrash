import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/load_state.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import 'households_provider.dart';
import 'households_service.dart';

class HouseholdDetailScreen extends StatelessWidget {
  const HouseholdDetailScreen({required this.householdId, super.key});

  final int householdId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          HouseholdsProvider(HouseholdsService(context.read<ApiClient>()))
            ..loadDetail(householdId),
      child: Scaffold(
        appBar: AppBar(title: const Text('Détail du ménage')),
        body: Consumer<HouseholdsProvider>(
          builder: (context, provider, _) {
            if (provider.detailState == LoadState.loading) {
              return const LoadingView();
            }
            if (provider.detailState == LoadState.error) {
              if (provider.detailStatusCode == 404) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Ménage introuvable.'),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Retour à la liste'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return ErrorView(
                provider.detailError ?? 'Impossible de charger ce ménage.',
                onRetry: () => provider.loadDetail(householdId),
              );
            }

            final household = provider.detail!;
            final location = household.hasLocation
                ? '${household.latitude!.toStringAsFixed(5)}, '
                      '${household.longitude!.toStringAsFixed(5)}'
                : 'Non définie';

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        _DetailRow(
                          icon: Icons.person_outline,
                          label: 'Nom',
                          value: household.name,
                        ),
                        _DetailRow(
                          icon: Icons.email_outlined,
                          label: 'E-mail',
                          value: household.email,
                        ),
                        _DetailRow(
                          icon: Icons.phone_outlined,
                          label: 'Téléphone',
                          value: household.phone?.isNotEmpty == true
                              ? household.phone!
                              : 'Non renseigné',
                        ),
                        _DetailRow(
                          icon: Icons.notes_outlined,
                          label: "Repère d'adresse",
                          value: household.addressNote?.isNotEmpty == true
                              ? household.addressNote!
                              : 'Non renseigné',
                        ),
                        _DetailRow(
                          icon: Icons.location_on_outlined,
                          label: 'Position',
                          value: location,
                        ),
                        _DetailRow(
                          icon: Icons.map_outlined,
                          label: 'Secteur',
                          value: household.sector?.name ?? 'Non défini',
                        ),
                        _DetailRow(
                          icon: Icons.delete_outline,
                          label: 'Signalements',
                          value: '${household.reportsCount ?? 0}',
                        ),
                        _DetailRow(
                          icon: Icons.access_time,
                          label: 'Dernière connexion',
                          value: household.lastLoginAt == null
                              ? 'Jamais'
                              : formatDateTime(household.lastLoginAt!),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(label, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Text(value),
    );
  }
}
