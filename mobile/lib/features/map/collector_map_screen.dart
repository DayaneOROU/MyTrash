import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/state/load_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../models/route_response.dart';
import '../../models/route_step.dart';
import 'route_provider.dart';
import 'widgets/route_map.dart';
import '../collector/widgets/collect_button.dart';

class CollectorMapScreen extends StatelessWidget {
  const CollectorMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _CollectorMapView();
  }
}

class _CollectorMapView extends StatefulWidget {
  const _CollectorMapView();

  @override
  State<_CollectorMapView> createState() => _CollectorMapViewState();
}

class _CollectorMapViewState extends State<_CollectorMapView> {
  RouteProvider? _provider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<RouteProvider>();
    if (_provider != provider) {
      _provider?.removeListener(_onProviderChanged);
      _provider = provider..addListener(_onProviderChanged);
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderChanged);
    super.dispose();
  }

  void _onProviderChanged() {
    final message = _provider?.refreshError;
    if (message == null || !mounted) return;
    _provider?.clearRefreshError();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RouteProvider>();

    return Scaffold(
      body: switch (provider.state) {
        LoadState.loading => const LoadingView(),
        LoadState.error => ErrorView(
            provider.error ?? 'Une erreur est survenue.',
            onRetry: provider.load,
          ),
        LoadState.ready => _content(context, provider),
      },
    );
  }

  Widget _content(BuildContext context, RouteProvider provider) {
    final route = provider.route!;

    return Stack(
      children: [
        Positioned.fill(
          child: CollectorRouteMap(
            route: route,
            mapPadding: const EdgeInsets.fromLTRB(48, 96, 48, 280),
          ),
        ),
        if (route.mode == 'approximate')
          Positioned(
            top: 0,
            left: 16,
            right: 84,
            child: SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.warningSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Itinéraire approximatif',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.warning,
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: 0,
          right: 16,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FloatingActionButton(
                heroTag: 'collector-recalc',
                tooltip: 'Recalculer',
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.primary,
                onPressed: provider.busy ? null : provider.load,
                child: provider.busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Icon(Icons.refresh),
              ),
            ),
          ),
        ),
        if (route.steps.isEmpty)
          const Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _EmptyBanner(),
          )
        else
          Positioned.fill(
            child: DraggableScrollableSheet(
              initialChildSize: 0.34,
              minChildSize: 0.30,
              maxChildSize: 0.82,
              snap: true,
              snapSizes: const [0.34, 0.82],
              builder: (context, scrollController) => _StopSheet(
                route: route,
                controller: scrollController,
                onChanged: provider.load,
              ),
            ),
          ),
      ],
    );
  }
}

class _StopSheet extends StatelessWidget {
  const _StopSheet({
    required this.route,
    required this.controller,
    required this.onChanged,
  });

  final RouteResponse route;
  final ScrollController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final steps = route.steps;
    final next = steps.first;
    final others = steps.skip(1).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.text.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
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
          const SizedBox(height: 12),
          const Text(
            'Prochain arrêt',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          _NextStop(step: next, onChanged: onChanged),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Autres arrêts (${others.length})',
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 8),
            for (final step in others)
              _OtherStopRow(
                key: ValueKey(step.id),
                step: step,
                onChanged: onChanged,
              ),
          ],
        ],
      ),
    );
  }
}

class _NextStop extends StatelessWidget {
  const _NextStop({required this.step, required this.onChanged});

  final RouteStep step;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final name = step.household?.name ?? 'Ménage inconnu';
    final distanceWord =
        step.step == 1 ? 'depuis vous' : "depuis l'arrêt précédent";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _MapStopNumber(number: step.step, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatDistance(step.distanceFromPreviousM)} $distanceWord',
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        CollectButton(reportId: step.id, onChanged: onChanged),
      ],
    );
  }
}

class _OtherStopRow extends StatelessWidget {
  const _OtherStopRow({
    super.key,
    required this.step,
    required this.onChanged,
  });

  final RouteStep step;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final name = step.household?.name ?? 'Ménage inconnu';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _MapStopNumber(number: step.step, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '${formatDistance(step.distanceFromPreviousM)} depuis l\'arrêt préc.',
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          CollectButton(
            reportId: step.id,
            onChanged: onChanged,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _MapStopNumber extends StatelessWidget {
  const _MapStopNumber({required this.number, required this.size});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: AppTheme.danger,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _EmptyBanner extends StatelessWidget {
  const _EmptyBanner();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppTheme.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: AppTheme.primary),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rien à ramasser',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Aucune poubelle pleine dans votre secteur.',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
