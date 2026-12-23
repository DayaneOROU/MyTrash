import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/state/load_state.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/report_admin_view.dart';
import '../../../models/report_status.dart';
import 'admin_reports_provider.dart';
import 'admin_reports_service.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          AdminReportsProvider(AdminReportsService(context.read<ApiClient>()))
            ..load(),
      child: const _AdminReportsView(),
    );
  }
}

class _AdminReportsView extends StatelessWidget {
  const _AdminReportsView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminReportsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Signalements')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _StatusFilter(
                        label: 'Tous',
                        selected: provider.status == null,
                        onSelected: () => provider.setStatus(null),
                      ),
                      _StatusFilter(
                        label: 'En attente',
                        selected: provider.status == ReportStatus.pending,
                        onSelected: () =>
                            provider.setStatus(ReportStatus.pending),
                      ),
                      _StatusFilter(
                        label: 'Ramassés',
                        selected: provider.status == ReportStatus.collected,
                        onSelected: () =>
                            provider.setStatus(ReportStatus.collected),
                      ),
                      _StatusFilter(
                        label: 'Annulés',
                        selected: provider.status == ReportStatus.cancelled,
                        onSelected: () =>
                            provider.setStatus(ReportStatus.cancelled),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _selectPeriod(context, provider),
                        icon: const Icon(Icons.date_range),
                        label: Text(_periodLabel(provider)),
                      ),
                      if (provider.from != null || provider.to != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Effacer la période',
                          onPressed: () => provider.setPeriod(null, null),
                          icon: const Icon(Icons.clear),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: _ReportsBody(provider: provider)),
          ],
        ),
      ),
    );
  }

  Future<void> _selectPeriod(
    BuildContext context,
    AdminReportsProvider provider,
  ) async {
    final today = DateTime.now();
    final initialRange = provider.from != null && provider.to != null
        ? DateTimeRange(start: provider.from!, end: provider.to!)
        : null;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDateRange: initialRange,
      helpText: 'Sélectionner une période',
      saveText: 'Appliquer',
    );
    if (range != null) {
      await provider.setPeriod(range.start, range.end);
    }
  }

  String _periodLabel(AdminReportsProvider provider) {
    if (provider.from == null || provider.to == null) return 'Période';
    return '${formatDate(provider.from!)} – ${formatDate(provider.to!)}';
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final Future<void> Function() onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) async => onSelected(),
    );
  }
}

class _ReportsBody extends StatelessWidget {
  const _ReportsBody({required this.provider});

  final AdminReportsProvider provider;

  @override
  Widget build(BuildContext context) {
    if (provider.state == LoadState.loading) return const LoadingView();
    if (provider.state == LoadState.error) {
      return ErrorView(
        provider.error ?? 'Impossible de charger les signalements.',
        onRetry: provider.load,
      );
    }
    if (provider.reports.isEmpty) {
      return RefreshIndicator(
        onRefresh: provider.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(
              height: 220,
              child: EmptyView('Aucun signalement trouvé.'),
            ),
          ],
        ),
      );
    }

    final hasMore = provider.meta?.hasNextPage ?? false;
    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: provider.reports.length + (hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == provider.reports.length) {
            return _LoadMoreButton(
              loading: provider.isLoadingMore,
              error: provider.error,
              onPressed: provider.loadMore,
            );
          }
          return _ReportTile(report: provider.reports[index]);
        },
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.report});

  final ReportAdminView report;

  @override
  Widget build(BuildContext context) {
    final household = report.household;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    household?.name ?? 'Ménage non renseigné',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(report.status),
              ],
            ),
            if (household?.phone?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(household!.phone!),
            ],
            const SizedBox(height: 12),
            _ReportDate(
              icon: Icons.schedule,
              text: report.reportedAt == null
                  ? 'Date du signalement non disponible'
                  : 'Signalé le ${formatDateTime(report.reportedAt!)}',
            ),
            if (report.collectedAt != null) ...[
              const SizedBox(height: 6),
              _ReportDate(
                icon: Icons.local_shipping_outlined,
                text:
                    'Ramassé le ${formatDateTime(report.collectedAt!)} par '
                    '${report.collector?.name ?? 'Éboueur non renseigné'}',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportDate extends StatelessWidget {
  const _ReportDate({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _LoadMoreButton extends StatelessWidget {
  const _LoadMoreButton({
    required this.loading,
    required this.error,
    required this.onPressed,
  });

  final bool loading;
  final String? error;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return Column(
        children: [
          Text(error!, textAlign: TextAlign.center),
          TextButton(
            onPressed: () async => onPressed(),
            child: const Text('Réessayer'),
          ),
        ],
      );
    }
    return Center(
      child: TextButton(
        onPressed: () async => onPressed(),
        child: const Text('Charger plus'),
      ),
    );
  }
}
