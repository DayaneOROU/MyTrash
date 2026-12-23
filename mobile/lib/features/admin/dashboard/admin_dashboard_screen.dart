import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/load_state.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../providers/auth_provider.dart';
import 'dashboard_provider.dart';
import 'dashboard_service.dart';
import 'widgets/latest_reports.dart';
import 'widgets/series_bars.dart';
import 'widgets/stat_card.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => DashboardProvider(
        DashboardService(context.read<ApiClient>()),
      )..load(),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DashboardProvider>();
    final user = context.watch<AuthProvider>().user;
    final sector = user?.sector?.name ?? '';
    final theme = Theme.of(context);
    final stats = provider.stats;

    if (provider.state == LoadState.loading) return LoadingView();
    if (provider.state == LoadState.error || stats == null) {
      return ErrorView(provider.error ?? 'Erreur', onRetry: provider.load);
    }

    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bonjour, ${user?.name ?? ''}',
                        style: theme.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text('Admin de secteur · $sector',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: provider.busy ? null : provider.load,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Actualiser'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: StatCard(
                    'Ménages', stats.households, Icons.home_work_outlined),
              ),
              Expanded(
                child: StatCard(
                    'Éboueurs', stats.collectors, Icons.people_outline),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: StatCard('En attente', stats.pendingReports,
                    Icons.warning_amber,
                    dot: true,
                    color: Theme.of(context).colorScheme.error),
              ),
              Expanded(
                child: StatCard('Ramassés aujourd’hui', stats.collectedToday,
                    Icons.check_circle_outline,
                    color: Theme.of(context).colorScheme.primary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (provider.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                provider.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          if (provider.series.isEmpty)
            SizedBox(height: 200, child: EmptyView('Aucune donnée'))
          else
            SeriesBars(
              provider.series,
              days: provider.days,
              onDays: provider.busy ? null : provider.changeDays,
              key: ValueKey(provider.days),
            ),
          const SizedBox(height: 16),
          LatestReports(provider.latest),
        ],
      ),
    );
  }
}
