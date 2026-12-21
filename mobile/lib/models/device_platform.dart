import 'json_utils.dart';

enum DevicePlatform {
  android('android'),

  ios('ios');

  final String apiValue;

  const DevicePlatform(this.apiValue);

  static DevicePlatform fromApi(String value) {
    for (final platform in DevicePlatform.values) {
      if (platform.apiValue == value) {
        return platform;
      }
    }
    throw UnknownEnumValueException('DevicePlatform', value);
  }
}
