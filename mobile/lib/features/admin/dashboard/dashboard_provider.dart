import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/state/load_state.dart';
import '../../../models/admin_stats.dart';
import '../../../models/daily_report_point.dart';
import '../../../models/report_admin_view.dart';
import 'dashboard_service.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._service);
  final DashboardService _service;

  LoadState state = LoadState.loading;
  AdminStats? stats;
  List<DailyReportPoint> series = [];
  List<ReportAdminView> latest = [];
  int days = 7;
  bool busy = false;
  String? error;

  Future<void> load() => _run(() async {
        final results = await Future.wait([
          _service.stats(),
          _service.series(days),
          _service.latest(),
        ]);
        stats = results[0] as AdminStats;
        series = results[1] as List<DailyReportPoint>;
        latest = results[2] as List<ReportAdminView>;
      });

  Future<void> changeDays(int value) => _run(() async {
        series = await _service.series(value);
        days = value;
      });

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    if (stats == null) state = LoadState.loading;
    notifyListeners();
    try {
      await action();
      state = LoadState.ready;
    } on ApiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Une erreur inattendue est survenue.');
    }
    busy = false;
    notifyListeners();
  }

  void _fail(String message) {
    error = message;
    if (stats == null) state = LoadState.error;
  }
}
