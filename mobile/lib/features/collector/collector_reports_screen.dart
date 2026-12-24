import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/state/load_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../models/route_response.dart';
import '../../models/route_step.dart';
import '../map/route_provider.dart';
import 'widgets/collect_button.dart';

class CollectorReportsScreen extends StatelessWidget {
  const CollectorReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _CollectorReportsView();
  }
}

class _CollectorReportsView extends StatelessWidget {
  const _CollectorReportsView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RouteProvider>();
    final route = provider.route;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => _refresh(context, provider),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
            children: [
              const Text(
                'Poubelles pleines',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              if (provider.state == LoadState.ready && route != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${route.count} à ramasser',
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.danger,
                  ),
                ),
                if (route.steps.length > 1) ...[
                  const SizedBox(height: 4),
                  const Text(
                    "Distances depuis l'arrêt précédent (le 1er depuis vous).",
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              switch (provider.state) {
                LoadState.loading => const SizedBox(
                    height: 300,
                    child: LoadingView(),
                  ),
                LoadState.error => SizedBox(
                    height: 300,
                    child: ErrorView(
                      provider.error ?? 'Une erreur est survenue.',
                      onRetry: provider.load,
                    ),
                  ),
                LoadState.ready => _ready(context, provider, route!),
              },
            ],
          ),
        ),
      ),
    );
  }

  Widget _ready(
    BuildContext context,
    RouteProvider provider,
    RouteResponse route,
  ) {
    if (route.steps.isEmpty) return const _EmptyState();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final step in route.steps)
          _StopCard(
            key: ValueKey(step.id),
            step: step,
            onTap: () => _openStopSheet(context, provider, step),
          ),
      ],
    );
  }

  Future<void> _refresh(BuildContext context, RouteProvider provider) async {
    await provider.load();
    final message = provider.refreshError;
    if (message != null && context.mounted) {
      provider.clearRefreshError();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  void _openStopSheet(
    BuildContext context,
    RouteProvider provider,
    RouteStep step,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _StopDetailSheet(
        step: step,
        onCollected: () {
          Navigator.of(sheetContext).pop();
          provider.load();
        },
      ),
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({super.key, required this.step, required this.onTap});

  final RouteStep step;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = step.household?.name ?? 'Ménage inconnu';
    final createdAt = step.createdAt;
    final distanceWord =
        step.step == 1 ? 'depuis vous' : "depuis l'arrêt préc.";

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              _StopNumber(step.step),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.text,
                      ),
                    ),
                    if (createdAt != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        formatAgo(createdAt),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatDistance(step.distanceFromPreviousM),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    distanceWord,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StopNumber extends StatelessWidget {
  const _StopNumber(this.number);

  final int number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        color: AppTheme.danger,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: const TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _StopDetailSheet extends StatelessWidget {
  const _StopDetailSheet({required this.step, required this.onCollected});

  final RouteStep step;
  final VoidCallback onCollected;

  @override
  Widget build(BuildContext context) {
    final name = step.household?.name ?? 'Ménage inconnu';
    final phone = step.household?.phone?.trim();
    final createdAt = step.createdAt;
    final distanceWord =
        step.step == 1 ? 'depuis vous' : "depuis l'arrêt précédent";

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCE5D8),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _StopNumber(step.step),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '${formatDistance(step.distanceFromPreviousM)} $distanceWord',
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppTheme.textMuted,
              ),
            ),
            if (createdAt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Signalée ${formatAgo(createdAt)}',
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
            if (phone != null && phone.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.phone_outlined,
                    size: 20,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    phone,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            CollectButton(
              reportId: step.id,
              onChanged: onCollected,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              color: AppTheme.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 48,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Tout est ramassé',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Aucune poubelle pleine dans votre secteur pour le moment.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppTheme.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
