import 'json_utils.dart';

class SectorRef {
  final int id;

  final String name;

  final String code;

  const SectorRef({required this.id, required this.name, required this.code});

  factory SectorRef.fromJson(Map<String, dynamic> json) {
    return SectorRef(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
      code: readString(json, 'code'),
    );
  }

  @override
  String toString() => 'SectorRef(id: $id, name: $name, code: $code)';
}
