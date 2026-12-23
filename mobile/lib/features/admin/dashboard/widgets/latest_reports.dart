import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/format.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../../models/report_admin_view.dart';

class LatestReports extends StatelessWidget {
  const LatestReports(this.reports, {super.key});

  final List<ReportAdminView> reports;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Derniers signalements',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            if (reports.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('Aucun signalement'),
              ),
            for (final report in reports) ...[
              const Divider(height: 20),
              _row(theme, report),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(ThemeData theme, ReportAdminView report) {
    final date = report.reportedAt;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report.household?.name ?? 'Ménage inconnu',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              if (date != null)
                Text(formatDateTime(date), style: theme.textTheme.bodySmall),
              Text(report.collector?.name ?? 'Non assigné',
                  style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 8),
        StatusChip(report.status),
      ],
    );
  }
}
