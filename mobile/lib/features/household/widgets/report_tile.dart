import 'package:material_ui/material_ui.dart';

import '../../../core/utils/format.dart';
import '../../../core/widgets/status_chip.dart';
import '../../../models/report.dart';

class ReportTile extends StatelessWidget {
  const ReportTile({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.reportedAt == null
                        ? 'Date indisponible'
                        : formatDateTime(report.reportedAt!),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                StatusChip(report.status),
              ],
            ),
            if (report.collectedAt != null) ...[
              const SizedBox(height: 10),
              Text('Ramassé le ${formatDateTime(report.collectedAt!)}'),
            ],
            if (report.collector != null) ...[
              const SizedBox(height: 4),
              Text('Collecteur : ${report.collector!.name}'),
            ],
          ],
        ),
      ),
    );
  }
}
