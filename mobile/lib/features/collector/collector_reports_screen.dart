import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/state/load_state.dart';
import '../../core/widgets/empty_view.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../providers/auth_provider.dart';
import 'collector_reports_provider.dart';
import 'collector_service.dart';
import 'widgets/report_tile.dart';

class CollectorReportsScreen extends StatelessWidget {
  const CollectorReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          CollectorReportsProvider(CollectorService(context.read<ApiClient>()))
            ..load(),
      child: const _CollectorReportsView(),
    );
  }
}

class _CollectorReportsView extends StatelessWidget {
  const _CollectorReportsView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CollectorReportsProvider>();

    return switch (provider.state) {
      LoadState.loading => const LoadingView(),
      LoadState.error => ErrorView(provider.error!, onRetry: provider.load),
      LoadState.ready => RefreshIndicator(
        onRefresh: provider.load,
        child: provider.items.isEmpty
            ? LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      _summary(context, provider),
                      SizedBox(
                        height: constraints.maxHeight,
                        child: const EmptyView('Rien à collecter'),
                      ),
                    ],
                  ),
                ),
              )
            : _list(context, provider),
      ),
    };
  }

  Widget _summary(BuildContext context, CollectorReportsProvider provider) {
    final sector =
        context.watch<AuthProvider>().user?.sector?.name ?? 'Secteur inconnu';
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Text(
        '${provider.meta?.total ?? provider.items.length} poubelles pleines — $sector',
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }

  Widget _list(BuildContext context, CollectorReportsProvider provider) {
    final count = provider.items.length;
    final hasNext = provider.meta?.hasNextPage ?? false;

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: count + (hasNext ? 2 : 1),
      itemBuilder: (context, index) {
        if (index == 0) return _summary(context, provider);
        if (index <= count) {
          final report = provider.items[index - 1];
          return ReportTile(
            key: ValueKey(report.id),
            report: report,
            onChanged: provider.load,
          );
        }
        return TextButton(
          onPressed: provider.loadingMore
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final failure = await provider.loadMore();
                  if (failure != null) {
                    messenger.showSnackBar(SnackBar(content: Text(failure)));
                  }
                },
          child: const Text('Charger plus'),
        );
      },
    );
  }
}
