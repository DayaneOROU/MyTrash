import 'device_platform.dart';
import 'json_utils.dart';

class DeviceToken {
  final int id;

  final DevicePlatform platform;

  final DateTime? lastUsedAt;

  const DeviceToken({required this.id, required this.platform, this.lastUsedAt});

  factory DeviceToken.fromJson(Map<String, dynamic> json) {
    return DeviceToken(
      id: readInt(json, 'id'),
      platform: DevicePlatform.fromApi(readString(json, 'platform')),
      lastUsedAt: readDateTimeOrNull(json, 'last_used_at'),
    );
  }

  @override
  String toString() =>
      'DeviceToken(id: $id, platform: ${platform.apiValue}, lastUsedAt: $lastUsedAt)';
}
