import '../../core/network/api_client.dart';
import '../../models/household_location_response.dart';
import '../../models/page_meta.dart';
import '../../models/report.dart';

class HouseholdService {
  HouseholdService(this._api);

  final ApiClient _api;

  Future<Report?> status() async {
    final body =
        await _api.get('/household/status') as Map<String, dynamic>;
    final data = body['data'];
    return data == null
        ? null
        : Report.fromJson(data as Map<String, dynamic>);
  }

  Future<Report> createReport() async {
    final body =
        await _api.post('/household/reports') as Map<String, dynamic>;
    return Report.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<({List<Report> items, PageMeta meta})> history(int page) async {
    final body = await _api.get(
      '/household/reports',
      query: {'page': page},
    ) as Map<String, dynamic>;
    return (
      items: (body['data'] as List)
          .map((item) => Report.fromJson(item as Map<String, dynamic>))
          .toList(),
      meta: PageMeta.fromJson(body['meta'] as Map<String, dynamic>),
    );
  }

  Future<Report> report(int id) async {
    final body =
        await _api.get('/household/reports/$id') as Map<String, dynamic>;
    return Report.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<Report> cancelReport(int id) async {
    final body = await _api.patch(
      '/household/reports/$id/cancel',
    ) as Map<String, dynamic>;
    return Report.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<HouseholdLocationResponse> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final body = await _api.patch(
      '/household/location',
      data: {'latitude': latitude, 'longitude': longitude},
    ) as Map<String, dynamic>;
    return HouseholdLocationResponse.fromJson(
      body['data'] as Map<String, dynamic>,
    );
  }
}
