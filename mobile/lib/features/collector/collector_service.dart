import '../../core/network/api_client.dart';
import '../../models/collect_result.dart';
import '../../models/page_meta.dart';
import '../../models/report_collector_view.dart';
import '../../models/sector_change_request.dart';
import '../../models/sector_ref.dart';

class CollectorService {
  CollectorService(this._api);
  final ApiClient _api;

  Future<({List<ReportCollectorView> items, PageMeta meta})> reports(
    int page, {
    ({double latitude, double longitude})? position,
  }) async {
    final body = await _api.get('/collector/reports', query: {
      'page': page,
      if (position != null) ...{
        'latitude': position.latitude,
        'longitude': position.longitude,
      },
    }) as Map<String, dynamic>;
    return (
      items: (body['data'] as List)
          .map((e) => ReportCollectorView.fromJson(e as Map<String, dynamic>))
          .toList(),
      meta: PageMeta.fromJson(body['meta'] as Map<String, dynamic>),
    );
  }

  Future<CollectResult> collect(int reportId) async {
    final body = await _api.post('/collector/reports/$reportId/collect')
        as Map<String, dynamic>;
    return CollectResult.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<List<SectorRef>> sectors() async {
    final body = await _api.get('/collector/sectors') as Map<String, dynamic>;
    return (body['data'] as List)
        .map((e) => SectorRef.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<({List<SectorChangeRequest> items, PageMeta meta})> sectorRequests(
    int page,
  ) async {
    final body = await _api.get(
      '/collector/sector-change-requests',
      query: {'page': page},
    ) as Map<String, dynamic>;
    return (
      items: (body['data'] as List)
          .map((e) => SectorChangeRequest.fromJson(e as Map<String, dynamic>))
          .toList(),
      meta: PageMeta.fromJson(body['meta'] as Map<String, dynamic>),
    );
  }

  Future<void> requestSectorChange(int toSectorId, {String? reason}) async {
    await _api.post('/collector/sector-change-requests', data: {
      'to_sector_id': toSectorId,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
  }
}