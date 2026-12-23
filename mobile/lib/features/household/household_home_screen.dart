import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/state/load_state.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../providers/auth_provider.dart';
import 'household_home_provider.dart';
import 'household_location_screen.dart';
import 'household_service.dart';
import 'widgets/pending_card.dart';
import 'widgets/report_button.dart';

class HouseholdHomeScreen extends StatelessWidget {
  const HouseholdHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HouseholdHomeProvider(
        HouseholdService(context.read<ApiClient>()),
      )..load(),
      child: const _HouseholdHomeView(),
    );
  }
}

class _HouseholdHomeView extends StatelessWidget {
  const _HouseholdHomeView();

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HouseholdHomeProvider>();
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(title: const Text('Accueil')),
      body: switch (home.state) {
        LoadState.loading => const LoadingView(),
        LoadState.error => ErrorView(
            home.error ?? 'Une erreur est survenue.',
            onRetry: home.load,
          ),
        LoadState.ready => RefreshIndicator(
            onRefresh: home.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Bonjour${user == null ? '' : ' ${user.name}'}',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _SectorSummary(name: user?.sector?.name),
                const SizedBox(height: 24),
                if (home.actionError != null) ...[
                  _ActionError(message: home.actionError!),
                  const SizedBox(height: 16),
                ],
                if (user?.latitude == null ||
                    user?.longitude == null ||
                    home.locationRequired)
                  _LocationPrompt(
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const HouseholdLocationScreen(),
                        ),
                      );
                      if (context.mounted) await home.load();
                    },
                  ),
                if (home.pending != null) ...[
                  PendingCard(
                    report: home.pending!,
                    busy: home.busy,
                    onCancel: home.cancelReport,
                  ),
                ] else if (user?.latitude != null &&
                    user?.longitude != null &&
                    !home.locationRequired) ...[
                  ReportButton(
                    busy: home.busy,
                    onConfirm: home.createReport,
                  ),
                ],
              ],
            ),
          ),
      },
    );
  }
}

class _SectorSummary extends StatelessWidget {
  const _SectorSummary({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.location_on_outlined, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text('Secteur : ${name ?? 'Non défini'}'),
        ),
      ],
    );
  }
}

class _LocationPrompt extends StatelessWidget {
  const _LocationPrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Définissez votre domicile pour signaler une poubelle pleine.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.home_outlined),
                label: const Text('Définir mon domicile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionError extends StatelessWidget {
  const _ActionError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: TextStyle(color: theme.colorScheme.onErrorContainer),
        ),
      ),
    );
  }
}
