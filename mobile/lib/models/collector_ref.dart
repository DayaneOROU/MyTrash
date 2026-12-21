import 'json_utils.dart';

class CollectorRef {
  final int id;

  final String name;

  const CollectorRef({required this.id, required this.name});

  factory CollectorRef.fromJson(Map<String, dynamic> json) {
    return CollectorRef(
      id: readInt(json, 'id'),
      name: readString(json, 'name'),
    );
  }

  @override
  String toString() => 'CollectorRef(id: $id, name: $name)';
}
