import 'collector_ref.dart';
import 'household_summary.dart';
import 'json_utils.dart';
import 'report_status.dart';
import 'sector_ref.dart';

class ReportAdminView {
  final int id;

  final ReportStatus status;

  final double latitude;

  final double longitude;

  final DateTime? reportedAt;

  final DateTime? collectedAt;

  final HouseholdSummary? household;

  final SectorRef? sector;

  final CollectorRef? collector;

  const ReportAdminView({
    required this.id,
    required this.status,
    required this.latitude,
    required this.longitude,
    this.reportedAt,
    this.collectedAt,
    this.household,
    this.sector,
    this.collector,
  });

  factory ReportAdminView.fromJson(Map<String, dynamic> json) {
    final status = ReportStatus.fromApi(readString(json, 'status'));
    final rawHousehold = json['household'];
    final household = rawHousehold == null
        ? null
        : HouseholdSummary.fromJson(asJsonObject(rawHousehold, 'household'));
    final rawSector = json['sector'];
    final sector =
        rawSector == null ? null : SectorRef.fromJson(asJsonObject(rawSector, 'sector'));
    final rawCollector = json['collector'];
    final collector = rawCollector == null
        ? null
        : CollectorRef.fromJson(asJsonObject(rawCollector, 'collector'));
    return ReportAdminView(
      id: readInt(json, 'id'),
      status: status,
      latitude: readDouble(json, 'latitude'),
      longitude: readDouble(json, 'longitude'),
      reportedAt: readDateTimeOrNull(json, 'reported_at'),
      collectedAt: readDateTimeOrNull(json, 'collected_at'),
      household: household,
      sector: sector,
      collector: collector,
    );
  }

  bool get isPending => status == ReportStatus.pending;

  @override
  String toString() =>
      'ReportAdminView(id: $id, status: ${status.apiValue}, household: $household)';
}
