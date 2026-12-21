import 'geo_position.dart';
import 'json_utils.dart';

// Le serveur normalise toujours en Polygon réduit à l'anneau extérieur.
class SectorBoundary {
  final String type;

  final List<List<GeoPosition>> rings;

  const SectorBoundary({required this.type, required this.rings});

  factory SectorBoundary.fromJson(Map<String, dynamic> json) {
    final type = readString(json, 'type');
    final rawRings = readList(json, 'coordinates');
    final rings = <List<GeoPosition>>[];
    for (final rawRing in rawRings) {
      if (rawRing is! List) {
        throw ModelFormatException(
          'SectorBoundary : anneau (tableau) attendu, reçu ${rawRing.runtimeType}.',
        );
      }
      rings.add(
        rawRing.map<GeoPosition>((position) => GeoPosition.fromJson(position)).toList(),
      );
    }
    return SectorBoundary(type: type, rings: rings);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'type': type,
        'coordinates': rings
            .map((ring) => ring.map((position) => position.toJson()).toList())
            .toList(),
      };

  @override
  String toString() =>
      'SectorBoundary(type: $type, anneaux: ${rings.length}, '
      'sommets: ${rings.isEmpty ? 0 : rings.first.length})';
}
