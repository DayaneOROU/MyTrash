import 'change_request_status.dart';
import 'collector_ref.dart';
import 'json_utils.dart';
import 'sector_ref.dart';

class SectorChangeRequest {
  final int id;

  final ChangeRequestStatus status;

  final SectorRef? fromSector;

  final SectorRef? toSector;

  final String? reason;

  final String? decisionNote;

  final DateTime? decidedAt;

  final CollectorRef? decidedBy;

  final DateTime? createdAt;

  const SectorChangeRequest({
    required this.id,
    required this.status,
    this.fromSector,
    this.toSector,
    this.reason,
    this.decisionNote,
    this.decidedAt,
    this.decidedBy,
    this.createdAt,
  });

  factory SectorChangeRequest.fromJson(Map<String, dynamic> json) {
    final status = ChangeRequestStatus.fromApi(readString(json, 'status'));
    final rawFrom = json['from_sector'];
    final fromSector =
        rawFrom == null ? null : SectorRef.fromJson(asJsonObject(rawFrom, 'from_sector'));
    final rawTo = json['to_sector'];
    final toSector =
        rawTo == null ? null : SectorRef.fromJson(asJsonObject(rawTo, 'to_sector'));
    final rawDecidedBy = json['decided_by'];
    final decidedBy = rawDecidedBy == null
        ? null
        : CollectorRef.fromJson(asJsonObject(rawDecidedBy, 'decided_by'));
    return SectorChangeRequest(
      id: readInt(json, 'id'),
      status: status,
      fromSector: fromSector,
      toSector: toSector,
      reason: readStringOrNull(json, 'reason'),
      decisionNote: readStringOrNull(json, 'decision_note'),
      decidedAt: readDateTimeOrNull(json, 'decided_at'),
      decidedBy: decidedBy,
      createdAt: readDateTimeOrNull(json, 'created_at'),
    );
  }

  bool get isPending => status == ChangeRequestStatus.pending;

  @override
  String toString() =>
      'SectorChangeRequest(id: $id, status: ${status.apiValue}, '
      'from: $fromSector, to: $toSector)';
}
