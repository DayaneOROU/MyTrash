import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_client.dart';
import '../../core/state/load_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/loading_view.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import 'household_home_provider.dart';
import 'household_location_screen.dart';
import 'household_service.dart';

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
    final theme = Theme.of(context);

    return Scaffold(
      body: switch (home.state) {
        LoadState.loading => const LoadingView(),
        LoadState.error => ErrorView(
            home.error ?? 'Une erreur est survenue.',
            onRetry: home.load,
          ),
        LoadState.ready => SafeArea(
            child: RefreshIndicator(
              onRefresh: home.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
                children: [
                  Text(
                    'Bonjour,',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppTheme.textMuted,
                    ),
                  ),
                  Text(
                    user?.name ?? '',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _SectorPill(name: user?.sector?.name),
                  ),
                  if (home.actionError != null) ...[
                    const SizedBox(height: 16),
                    _ActionBanner(message: home.actionError!),
                  ],
                  if (user?.latitude == null ||
                      user?.longitude == null ||
                      home.locationRequired) ...[
                    const SizedBox(height: 24),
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
                  ],
                  if (user?.latitude != null &&
                      user?.longitude != null &&
                      !home.locationRequired) ...[
                    const SizedBox(height: 28),
                    if (home.pending != null)
                      _PendingHero(
                        report: home.pending!,
                        busy: home.busy,
                        onCancel: home.cancelReport,
                      )
                    else
                      _ReportHero(busy: home.busy, onConfirm: home.createReport),
                  ],
                ],
              ),
            ),
          ),
      },
    );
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

class _ActionBanner extends StatelessWidget {
  const _ActionBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.dangerSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.danger, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppTheme.danger,
              ),
            ),
          ),
        ],
      ),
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
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppTheme.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.home_outlined,
                    color: AppTheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Définissez votre domicile',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Pour signaler une poubelle pleine, nous avons besoin de votre position.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppTheme.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.my_location, size: 20),
                label: const Text('Définir mon domicile'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportHero extends StatelessWidget {
  const _ReportHero({required this.busy, required this.onConfirm});

  final bool busy;
  final Future<bool> Function() onConfirm;

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Signaler une poubelle pleine ?'),
        content: const Text(
          'Les éboueurs seront informés de votre signalement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final succeeded = await onConfirm();
    if (!succeeded || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Votre signalement a été envoyé.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _HaloButton(
          color: AppTheme.primary,
          icon: Icons.delete_outline,
          semanticLabel: 'Signaler une poubelle pleine',
          busy: busy,
          onTap: () => _confirm(context),
        ),
        const SizedBox(height: 28),
        Text('Poubelle pleine ?', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Touchez le bouton pour la signaler',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textMuted,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _PendingHero extends StatelessWidget {
  const _PendingHero({
    required this.report,
    required this.busy,
    required this.onCancel,
  });

  final Report report;
  final bool busy;
  final Future<bool> Function() onCancel;

  Future<void> _confirmCancellation(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Annuler le signalement ?'),
        content: const Text(
          'Les éboueurs ne seront plus informés de cette demande.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Garder'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Annuler le signalement'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final succeeded = await onCancel();
    if (!succeeded || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Votre signalement a été annulé.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        _HaloButton(
          color: AppTheme.warning,
          icon: Icons.schedule,
          semanticLabel: 'Signalement en attente de ramassage',
          busy: false,
          onTap: null,
        ),
        const SizedBox(height: 28),
        Text(
          'Ramassage en attente',
          style: theme.textTheme.titleLarge?.copyWith(color: AppTheme.warning),
        ),
        const SizedBox(height: 8),
        Text(
          report.reportedAt == null
              ? 'Date du signalement indisponible'
              : 'Signalé le ${formatDateTime(report.reportedAt!)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppTheme.textMuted,
          ),
          textAlign: TextAlign.center,
        ),
        if (report.isCancellable) ...[
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: busy ? null : () => _confirmCancellation(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.danger,
                side: const BorderSide(color: AppTheme.danger),
              ),
              child: Text(busy ? 'Annulation en cours…' : 'Annuler mon signalement'),
            ),
          ),
        ],
      ],
    );
  }
}

class _HaloButton extends StatelessWidget {
  const _HaloButton({
    required this.color,
    required this.icon,
    required this.semanticLabel,
    required this.busy,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String semanticLabel;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 290,
        height: 290,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 290,
              height: 290,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.08),
              ),
            ),
            Semantics(
              button: true,
              label: semanticLabel,
              child: GestureDetector(
                onTap: onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35),
                        blurRadius: 40,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Center(
                    child: busy
                        ? const SizedBox(
                            width: 44,
                            height: 44,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 4,
                            ),
                          )
                        : Icon(icon, size: 88, color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
