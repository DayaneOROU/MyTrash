import '../../../core/network/api_client.dart';
import '../../../models/page_meta.dart';
import '../../../models/report_admin_view.dart';
import '../../../models/report_status.dart';

class AdminReportsService {
  AdminReportsService(this._api);

  final ApiClient _api;

  Future<({List<ReportAdminView> items, PageMeta meta})> list({
    required int page,
    ReportStatus? status,
    DateTime? from,
    DateTime? to,
  }) async {
    final query = <String, dynamic>{'page': page};
    if (status != null) query['status'] = status.apiValue;
    if (from != null) query['from'] = _formatDate(from);
    if (to != null) query['to'] = _formatDate(to);

    final body =
        await _api.get('/admin/reports', query: query) as Map<String, dynamic>;
    final items = (body['data'] as List<dynamic>)
        .map((item) => ReportAdminView.fromJson(item as Map<String, dynamic>))
        .toList();
    final meta = PageMeta.fromJson(body['meta'] as Map<String, dynamic>);
    return (items: items, meta: meta);
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
