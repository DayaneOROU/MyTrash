import 'package:material_ui/material_ui.dart';

import '../../../core/utils/format.dart';
import '../../../models/report.dart';

class PendingCard extends StatelessWidget {
  const PendingCard({
    super.key,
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
    final colorScheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_active_outlined,
                    color: colorScheme.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Les éboueurs ont été prévenus',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              report.reportedAt == null
                  ? 'Date du signalement indisponible'
                  : 'Signalé le ${formatDateTime(report.reportedAt!)}',
              style: theme.textTheme.bodyMedium,
            ),
            if (report.isCancellable) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed:
                      busy ? null : () => _confirmCancellation(context),
                  child: Text(
                    busy ? 'Annulation en cours…' : 'Annuler mon signalement',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
