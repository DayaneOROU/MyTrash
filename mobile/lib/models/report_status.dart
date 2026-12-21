import 'json_utils.dart';

enum ReportStatus {
  pending('pending'),

  collected('collected'),

  cancelled('cancelled');

  final String apiValue;

  const ReportStatus(this.apiValue);

  String get label {
    switch (this) {
      case ReportStatus.pending:
        return 'En attente';
      case ReportStatus.collected:
        return 'Ramassé';
      case ReportStatus.cancelled:
        return 'Annulé';
    }
  }

  static ReportStatus fromApi(String value) {
    for (final status in ReportStatus.values) {
      if (status.apiValue == value) {
        return status;
      }
    }
    throw UnknownEnumValueException('ReportStatus', value);
  }
}
