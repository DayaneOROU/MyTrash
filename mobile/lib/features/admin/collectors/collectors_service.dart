import '../../../core/network/api_client.dart';
import '../../../models/admin_user.dart';
import '../../../models/page_meta.dart';
import '../../../models/temporary_password_response.dart';

class CollectorsService {
  CollectorsService(this._api);
  final ApiClient _api;

  Future<({List<AdminUser> items, PageMeta meta})> list({
    required int page,
    String search = '',
    bool? isActive,
  }) async {
    final body = await _api.get('/admin/users', query: {
      'role': 'collector',
      'page': page,
      if (search.isNotEmpty) 'search': search,
      'is_active': ?isActive,
    }) as Map<String, dynamic>;
    return (
      items: (body['data'] as List)
          .map((e) => AdminUser.fromJson(e as Map<String, dynamic>))
          .toList(),
      meta: PageMeta.fromJson(body['meta'] as Map<String, dynamic>),
    );
  }

  Future<TemporaryPasswordResponse> create({
    required String name,
    required String email,
    String phone = '',
  }) async {
    final body = await _api.post('/admin/users', data: {
      'name': name,
      'email': email,
      if (phone.isNotEmpty) 'phone': phone,
      'role': 'collector',
    }) as Map<String, dynamic>;
    return TemporaryPasswordResponse.fromJson(
        body['data'] as Map<String, dynamic>);
  }

  Future<AdminUser> find(int id) async {
    final body = await _api.get('/admin/users/$id') as Map<String, dynamic>;
    return AdminUser.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> update(int id, {required String name, required String phone}) =>
      _api.put('/admin/users/$id', data: {
        'name': name,
        'phone': phone.isEmpty ? null : phone,
      });

  Future<void> setActive(int id, bool active) => _api
      .patch('/admin/users/$id/${active ? 'activate' : 'deactivate'}');

  Future<TemporaryPasswordResponse> resetPassword(int id) async {
    final body = await _api.post('/admin/users/$id/reset-password')
        as Map<String, dynamic>;
    return TemporaryPasswordResponse.fromJson(
        body['data'] as Map<String, dynamic>);
  }

  Future<void> delete(int id) => _api.delete('/admin/users/$id');
}
