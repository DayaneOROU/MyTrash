import '../../../core/network/api_client.dart';
import '../../../models/admin_stats.dart';
import '../../../models/daily_report_point.dart';
import '../../../models/report_admin_view.dart';

class DashboardService {
  DashboardService(this._api);
  final ApiClient _api;

  Future<AdminStats> stats() async {
    final body = await _api.get('/admin/stats') as Map<String, dynamic>;
    return AdminStats.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<List<DailyReportPoint>> series(int days) async {
    final body = await _api.get('/admin/reports/series', query: {'days': days})
        as Map<String, dynamic>;
    return (body['data'] as List)
        .map((e) => DailyReportPoint.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ReportAdminView>> latest() async {
    final body = await _api.get('/admin/reports', query: {'page': 1})
        as Map<String, dynamic>;
    return (body['data'] as List)
        .take(5)
        .map((e) => ReportAdminView.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
