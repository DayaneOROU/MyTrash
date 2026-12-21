import 'json_utils.dart';

class ValidationError {
  final String message;

  // Absent sur certains 422 métier levés par invalid(msg, [], 422).
  final Map<String, List<String>>? errors;

  const ValidationError({required this.message, this.errors});

  factory ValidationError.fromJson(Map<String, dynamic> json) {
    final message = readString(json, 'message');
    final rawErrors = json['errors'];
    if (rawErrors == null) {
      return ValidationError(message: message);
    }
    if (rawErrors is! Map) {
      throw ModelFormatException(
        'ValidationError.errors : objet attendu, reçu ${rawErrors.runtimeType}.',
      );
    }
    final errors = <String, List<String>>{};
    rawErrors.forEach((field, messages) {
      if (messages is! List) {
        throw ModelFormatException(
          'ValidationError.errors["$field"] : tableau attendu, '
          'reçu ${messages.runtimeType}.',
        );
      }
      errors[field.toString()] = messages.map((item) => item.toString()).toList();
    });
    return ValidationError(message: message, errors: errors);
  }

  List<String> get allMessages {
    if (errors == null) {
      return <String>[message];
    }
    return errors!.values.expand((messages) => messages).toList();
  }

  @override
  String toString() => 'ValidationError(message: $message, errors: $errors)';
}
