import 'package:material_ui/material_ui.dart';

import '../../../core/utils/format.dart';
import '../../../models/report_collector_view.dart';
import 'collect_button.dart';

class ReportTile extends StatelessWidget {
  const ReportTile({super.key, required this.report, required this.onChanged});

  final ReportCollectorView report;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = report.household?.name ?? 'Ménage inconnu';
    final phone = report.household?.phone;
    final createdAt = report.createdAt;
    final distance = report.distanceM;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: theme.textTheme.titleMedium),
            if (phone != null && phone.isNotEmpty) Text(phone),
            if (createdAt != null)
              Text('Signalé le ${formatDateTime(createdAt)}'),
            if (distance != null)
              Text(
                distance >= 1000
                    ? '${(distance / 1000).toStringAsFixed(1)} km'
                    : '${distance.round()} m',
              ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: CollectButton(reportId: report.id, onChanged: onChanged),
            ),
          ],
        ),
      ),
    );
  }
}
