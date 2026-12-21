import 'json_utils.dart';

class DailyReportPoint {
  final DateTime date;

  final int pending;

  final int collected;

  final int cancelled;

  final int total;

  const DailyReportPoint({
    required this.date,
    required this.pending,
    required this.collected,
    required this.cancelled,
    required this.total,
  });

  factory DailyReportPoint.fromJson(Map<String, dynamic> json) {
    final date = readDateTime(json, 'date');
    if (json['date'] is! String || (json['date'] as String).length != 10) {
      throw ModelFormatException(
        'DailyReportPoint.date : format Y-m-d attendu, reçu ${json['date']}.',
      );
    }
    return DailyReportPoint(
      date: date,
      pending: readInt(json, 'pending'),
      collected: readInt(json, 'collected'),
      cancelled: readInt(json, 'cancelled'),
      total: readInt(json, 'total'),
    );
  }

  @override
  String toString() =>
      'DailyReportPoint(date: ${date.toIso8601String().substring(0, 10)}, '
      'pending: $pending, collected: $collected, cancelled: $cancelled, total: $total)';
}
