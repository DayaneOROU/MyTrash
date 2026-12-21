class ModelFormatException implements Exception {
  final String message;

  const ModelFormatException(this.message);

  @override
  String toString() => 'ModelFormatException: $message';
}

class UnknownEnumValueException implements Exception {
  final String enumName;

  final String value;

  const UnknownEnumValueException(this.enumName, this.value);

  @override
  String toString() =>
      'UnknownEnumValueException: valeur "$value" inconnue pour $enumName.';
}

Map<String, dynamic> asJsonObject(Object? value, String context) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }
  throw ModelFormatException(
    '$context : objet JSON attendu, reçu ${value.runtimeType}.',
  );
}

double? _toDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value);
  }
  return null;
}

int? _toInt(Object? value) {
  if (value is int) {
    return value;
  }
  // round() de PHP rend un float : 105.0 arrive pour un entier attendu.
  if (value is double) {
    return value.toInt();
  }
  if (value is String) {
    final parsed = double.tryParse(value);
    return parsed?.toInt();
  }
  return null;
}

String readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) {
    return value;
  }
  throw ModelFormatException(
    'champ "$key" : chaîne attendue, reçu ${value.runtimeType}.',
  );
}

String? readStringOrNull(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is String) {
    return value;
  }
  throw ModelFormatException(
    'champ "$key" : chaîne ou null attendu, reçu ${value.runtimeType}.',
  );
}

double readDouble(Map<String, dynamic> json, String key) {
  final parsed = _toDouble(json[key]);
  if (parsed == null) {
    throw ModelFormatException(
      'champ "$key" : nombre attendu, reçu ${json[key].runtimeType}.',
    );
  }
  return parsed;
}

double? readDoubleOrNull(Map<String, dynamic> json, String key) {
  if (json[key] == null) {
    return null;
  }
  return readDouble(json, key);
}

int readInt(Map<String, dynamic> json, String key) {
  final parsed = _toInt(json[key]);
  if (parsed == null) {
    throw ModelFormatException(
      'champ "$key" : entier attendu, reçu ${json[key].runtimeType}.',
    );
  }
  return parsed;
}

int? readIntOrNull(Map<String, dynamic> json, String key) {
  if (json[key] == null) {
    return null;
  }
  return readInt(json, key);
}

bool readBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) {
    return value;
  }
  throw ModelFormatException(
    'champ "$key" : booléen attendu, reçu ${value.runtimeType}.',
  );
}

DateTime readDateTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) {
    try {
      return DateTime.parse(value);
    } on FormatException catch (error) {
      throw ModelFormatException(
        'champ "$key" : date ISO 8601 invalide ("$value") — ${error.message}.',
      );
    }
  }
  throw ModelFormatException(
    'champ "$key" : date ISO 8601 attendue, reçu ${value.runtimeType}.',
  );
}

DateTime? readDateTimeOrNull(Map<String, dynamic> json, String key) {
  if (json[key] == null) {
    return null;
  }
  return readDateTime(json, key);
}

T readObject<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic> json) parse,
) {
  if (json[key] == null) {
    throw ModelFormatException('champ "$key" : objet attendu, reçu null.');
  }
  return parse(asJsonObject(json[key], key));
}

T? readObjectOrNull<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic> json) parse,
) {
  if (json[key] == null) {
    return null;
  }
  return parse(asJsonObject(json[key], key));
}

List<dynamic> readList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is List) {
    return value;
  }
  throw ModelFormatException(
    'champ "$key" : tableau attendu, reçu ${value.runtimeType}.',
  );
}

List<dynamic>? readListOrNull(Map<String, dynamic> json, String key) {
  if (json[key] == null) {
    return null;
  }
  return readList(json, key);
}

Map<String, dynamic>? readJsonMapOrNull(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is Map) {
    return value.map((mapKey, mapValue) => MapEntry(mapKey.toString(), mapValue));
  }
  throw ModelFormatException(
    'champ "$key" : objet JSON ou null attendu, reçu ${value.runtimeType}.',
  );
}
