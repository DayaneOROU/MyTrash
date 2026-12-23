import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/state/load_state.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import 'household_history_provider.dart';
import 'household_service.dart';
import 'widgets/report_tile.dart';

class HouseholdHistoryScreen extends StatelessWidget {
  const HouseholdHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => HouseholdHistoryProvider(
        HouseholdService(context.read<ApiClient>()),
      )..load(),
      child: const _HouseholdHistoryView(),
    );
  }
}

class _HouseholdHistoryView extends StatelessWidget {
  const _HouseholdHistoryView();

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HouseholdHistoryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: switch (history.state) {
        LoadState.loading => const LoadingView(),
        LoadState.error => ErrorView(
            history.error ?? 'Une erreur est survenue.',
            onRetry: history.load,
          ),
        LoadState.ready => RefreshIndicator(
            onRefresh: history.load,
            child: history.reports.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(
                        height: 360,
                        child: EmptyView('Aucun signalement pour l’instant'),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: history.reports.length +
                        (history.meta?.hasNextPage == true ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index < history.reports.length) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ReportTile(report: history.reports[index]),
                        );
                      }
                      return _LoadMore(
                        busy: history.loadingMore,
                        error: history.paginationError,
                        onTap: history.loadMore,
                      );
                    },
                  ),
          ),
      },
    );
  }
}

class _LoadMore extends StatelessWidget {
  const _LoadMore({
    required this.busy,
    required this.error,
    required this.onTap,
  });

  final bool busy;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (busy) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(error!, textAlign: TextAlign.center),
            TextButton(onPressed: onTap, child: const Text('Réessayer')),
          ],
        ),
      );
    }

    return Center(
      child: TextButton(
        onPressed: onTap,
        child: const Text('Charger plus'),
      ),
    );
  }
}
