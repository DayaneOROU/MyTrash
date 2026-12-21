import 'collector_ref.dart';
import 'json_utils.dart';
import 'report_status.dart';
import 'sector_ref.dart';

class Report {
  final int id;

  final ReportStatus status;

  final double latitude;

  final double longitude;

  final SectorRef? sector;

  final DateTime? reportedAt;

  final DateTime? collectedAt;

  final CollectorRef? collector;

  const Report({
    required this.id,
    required this.status,
    required this.latitude,
    required this.longitude,
    this.sector,
    this.reportedAt,
    this.collectedAt,
    this.collector,
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    final status = ReportStatus.fromApi(readString(json, 'status'));
    final rawSector = json['sector'];
    final sector =
        rawSector == null ? null : SectorRef.fromJson(asJsonObject(rawSector, 'sector'));
    final rawCollector = json['collector'];
    final collector = rawCollector == null
        ? null
        : CollectorRef.fromJson(asJsonObject(rawCollector, 'collector'));
    return Report(
      id: readInt(json, 'id'),
      status: status,
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
      sector: sector,
      reportedAt: readDateTimeOrNull(json, 'reported_at'),
      collectedAt: readDateTimeOrNull(json, 'collected_at'),
      collector: collector,
    );
  }

  bool get isCancellable => status == ReportStatus.pending;

  @override
  String toString() =>
      'Report(id: $id, status: ${status.apiValue}, reportedAt: $reportedAt)';
}
