import '../../../core/network/api_client.dart';
import '../../../models/household.dart';
import '../../../models/page_meta.dart';

class HouseholdsService {
  HouseholdsService(this._api);

  final ApiClient _api;

  Future<({List<Household> items, PageMeta meta})> list({
    required int page,
    String? search,
  }) async {
    final query = <String, dynamic>{'page': page};
    final normalizedSearch = search?.trim();
    if (normalizedSearch != null && normalizedSearch.isNotEmpty) {
      query['search'] = normalizedSearch;
    }

    final body = await _api.get(
      '/admin/households',
      query: query,
    ) as Map<String, dynamic>;
    final items = (body['data'] as List<dynamic>)
        .map((item) => Household.fromJson(item as Map<String, dynamic>))
        .toList();
    final meta = PageMeta.fromJson(body['meta'] as Map<String, dynamic>);
    return (items: items, meta: meta);
  }

  Future<Household> detail(int id) async {
    final body =
        await _api.get('/admin/households/$id') as Map<String, dynamic>;
    return Household.fromJson(body['data'] as Map<String, dynamic>);
  }
}
