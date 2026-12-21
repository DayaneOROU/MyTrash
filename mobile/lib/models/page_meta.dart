import 'json_utils.dart';

class PageMeta {
  final int currentPage;

  final int perPage;

  final int lastPage;

  final int total;

  const PageMeta({
    required this.currentPage,
    required this.perPage,
    required this.lastPage,
    required this.total,
  });

  factory PageMeta.fromJson(Map<String, dynamic> json) {
    return PageMeta(
      currentPage: readInt(json, 'current_page'),
      perPage: readInt(json, 'per_page'),
      lastPage: readInt(json, 'last_page'),
      total: readInt(json, 'total'),
    );
  }

  bool get hasNextPage => currentPage < lastPage;

  @override
  String toString() =>
      'PageMeta(currentPage: $currentPage, perPage: $perPage, '
      'lastPage: $lastPage, total: $total)';
}
