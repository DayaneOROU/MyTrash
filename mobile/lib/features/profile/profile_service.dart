import '../../core/network/api_client.dart';
import '../../models/json_utils.dart';
import '../../models/user.dart';

class ProfileService {
  ProfileService(this._api);
  final ApiClient _api;

  Future<User> update({
    required String name,
    String? phone,
    String? addressNote,
    bool includeAddressNote = false,
  }) async {
    final data = <String, dynamic>{
      'name': name,
      'phone': phone,
      if (includeAddressNote) 'address_note': addressNote,
    };
    final body =
        await _api.patch('/auth/me', data: data) as Map<String, dynamic>;
    return readObject<User>(body, 'user', User.fromJson);
  }
}
