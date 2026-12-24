import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/state/load_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../models/route_response.dart';
import '../../models/route_step.dart';
import '../../providers/auth_provider.dart';
import '../map/route_provider.dart';
import '../map/widgets/route_map.dart';
import '../shell/tab_shell.dart';

class CollectorHomeScreen extends StatelessWidget {
  const CollectorHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _CollectorHomeView();
  }
}

class _CollectorHomeView extends StatelessWidget {
  const _CollectorHomeView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RouteProvider>();
    final user = context.watch<AuthProvider>().user;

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
                'Bonjour,',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: AppTheme.textMuted,
                ),
              ),
              Text(
                _firstName(user?.name),
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: _SectorPill(name: user?.sector?.name),
              ),
              const SizedBox(height: 24),
              switch (provider.state) {
                LoadState.loading => const SizedBox(
                    height: 320,
                    child: LoadingView(),
                  ),
                LoadState.error => SizedBox(
                    height: 320,
                    child: ErrorView(
                      provider.error ?? 'Une erreur est survenue.',
                      onRetry: provider.load,
                    ),
                  ),
                LoadState.ready => _ready(context, provider, provider.route!),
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
    final next = route.steps.isEmpty ? null : route.steps.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatCard(
          label: 'À ramasser',
          value: route.count,
          icon: Icons.delete_outline,
          color: AppTheme.danger,
          background: AppTheme.dangerSoft,
        ),
        const SizedBox(height: 16),
        if (next != null) ...[
          _NextStopCard(
            step: next,
            onStart: () => TabShellScope.select(context, 2),
          ),
          const SizedBox(height: 16),
        ],
        _MapPreviewCard(
          route: route,
          onOpen: () => TabShellScope.select(context, 2),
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

  String _firstName(String? name) {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

class _SectorPill extends StatelessWidget {
  const _SectorPill({required this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primarySoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.primary),
          const SizedBox(width: 6),
          Text(
            'Secteur : ${name ?? 'non défini'}',
            style: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: background,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$value',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: color,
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

class _NextStopCard extends StatelessWidget {
  const _NextStopCard({required this.step, required this.onStart});

  final RouteStep step;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final name = step.household?.name ?? 'Ménage inconnu';
    final distanceWord =
        step.step == 1 ? 'depuis vous' : "depuis l'arrêt précédent";

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Prochaine poubelle',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 14),
            Row(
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
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.route, size: 20),
              label: const Text("Démarrer l'itinéraire"),
            ),
          ],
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

class _MapPreviewCard extends StatelessWidget {
  const _MapPreviewCard({required this.route, required this.onOpen});

  final RouteResponse route;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 170,
            child: AbsorbPointer(
              child: CollectorRouteMap(
                route: route,
                interactive: false,
                mapPadding: const EdgeInsets.all(32),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Carte du secteur',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Voir la carte'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
