import 'json_utils.dart';
import 'report_status.dart';

class CollectResult {
  final int id;

  final ReportStatus status;

  final DateTime? collectedAt;

  final int collectedBy;

  const CollectResult({
    required this.id,
    required this.status,
    required this.collectedBy,
    this.collectedAt,
  });

  factory CollectResult.fromJson(Map<String, dynamic> json) {
    return CollectResult(
      id: readInt(json, 'id'),
      status: ReportStatus.fromApi(readString(json, 'status')),
      collectedAt: readDateTimeOrNull(json, 'collected_at'),
      collectedBy: readInt(json, 'collected_by'),
    );
  }

  @override
  String toString() =>
      'CollectResult(id: $id, status: ${status.apiValue}, '
      'collectedBy: $collectedBy)';
}
