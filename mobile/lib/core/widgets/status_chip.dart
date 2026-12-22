import 'package:material_ui/material_ui.dart';

import '../../models/report_status.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final ReportStatus status;

  Color get _color {
    switch (status) {
      case ReportStatus.pending:
        return const Color(0xFFEF6C00);
      case ReportStatus.collected:
        return const Color(0xFF2E7D32);
      case ReportStatus.cancelled:
        return const Color(0xFFD32F2F);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: _color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
