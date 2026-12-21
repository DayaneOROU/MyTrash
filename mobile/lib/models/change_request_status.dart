import 'json_utils.dart';

enum ChangeRequestStatus {
  pending('pending'),

  approved('approved'),

  rejected('rejected');

  final String apiValue;

  const ChangeRequestStatus(this.apiValue);

  String get label {
    switch (this) {
      case ChangeRequestStatus.pending:
        return 'En attente';
      case ChangeRequestStatus.approved:
        return 'Approuvée';
      case ChangeRequestStatus.rejected:
        return 'Refusée';
    }
  }

  static ChangeRequestStatus fromApi(String value) {
    for (final status in ChangeRequestStatus.values) {
      if (status.apiValue == value) {
        return status;
      }
    }
    throw UnknownEnumValueException('ChangeRequestStatus', value);
  }
}
