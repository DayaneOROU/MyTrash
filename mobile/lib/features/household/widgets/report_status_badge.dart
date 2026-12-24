import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/report_status.dart';

class ReportStatusBadge extends StatelessWidget {
  const ReportStatusBadge(this.status, {super.key});

  final ReportStatus status;

  Color get _color {
    switch (status) {
      case ReportStatus.pending:
        return AppTheme.warning;
      case ReportStatus.collected:
        return AppTheme.primary;
      case ReportStatus.cancelled:
        return AppTheme.danger;
    }
  }

  Color get _background {
    switch (status) {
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: _color,
        ),
      ),
    );
  }
}
