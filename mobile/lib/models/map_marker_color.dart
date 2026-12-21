import 'json_utils.dart';

enum MapMarkerColor {
  green('green'),

  red('red');

  final String apiValue;

  const MapMarkerColor(this.apiValue);

  static MapMarkerColor fromApi(String value) {
    for (final color in MapMarkerColor.values) {
      if (color.apiValue == value) {
        return color;
      }
    }
    throw UnknownEnumValueException('MapMarkerColor', value);
  }
}
