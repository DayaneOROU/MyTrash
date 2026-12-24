import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../models/report.dart';
import '../../../models/report_status.dart';
import 'report_status_badge.dart';

class ReportTile extends StatelessWidget {
  const ReportTile({super.key, required this.report});

  final Report report;

  IconData get _icon {
    switch (report.status) {
      case ReportStatus.pending:
        return Icons.schedule;
      case ReportStatus.collected:
        return Icons.check_circle_outline;
      case ReportStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  Color get _iconColor {
    switch (report.status) {
      case ReportStatus.pending:
        return AppTheme.warning;
      case ReportStatus.collected:
        return AppTheme.primary;
      case ReportStatus.cancelled:
        return AppTheme.danger;
    }
  }

  Color get _iconBackground {
    switch (report.status) {
      case ReportStatus.pending:
        return AppTheme.warningSoft;
      case ReportStatus.collected:
        return AppTheme.primarySoft;
      case ReportStatus.cancelled:
        return AppTheme.dangerSoft;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _iconBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(_icon, color: _iconColor, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.reportedAt == null
                        ? 'Date indisponible'
                        : formatDate(report.reportedAt!),
                    style: theme.textTheme.titleSmall,
                  ),
                  if (report.reportedAt != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      formatTime(report.reportedAt!),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (report.collectedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Ramassé le ${formatDateTime(report.collectedAt!)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (report.collector != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Collecteur : ${report.collector!.name}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            ReportStatusBadge(report.status),
          ],
        ),
      ),
    );
  }
}
