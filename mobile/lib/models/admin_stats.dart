import 'json_utils.dart';

class AdminStats {
  final int households;

  final int collectors;

  final int pendingReports;

  final int collectedToday;

  const AdminStats({
    required this.households,
    required this.collectors,
    required this.pendingReports,
    required this.collectedToday,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      households: readInt(json, 'households'),
      collectors: readInt(json, 'collectors'),
      pendingReports: readInt(json, 'pending_reports'),
      collectedToday: readInt(json, 'collected_today'),
    );
  }

  @override
  String toString() =>
      'AdminStats(households: $households, collectors: $collectors, '
      'pendingReports: $pendingReports, collectedToday: $collectedToday)';
}
