// Erreur "métier" renvoyée par l'API, lisible directement dans l'interface
class ApiException implements Exception {
  final int? statusCode; // Code HTTP (401, 403, 422, 429...), null si pas de réseau
  final String message; // Message à afficher à l'utilisateur
  final Map<String, List<String>> fieldErrors; // Erreurs par champ (cas 422)

  ApiException({
    this.statusCode,
    required this.message,
    this.fieldErrors = const {},
  });

  // Raccourcis pratiques pour tester le type d'erreur
  bool get isUnauthorized => statusCode == 401; // Token invalide ou expiré
  bool get isForbidden => statusCode == 403; // Rôle non autorisé / compte désactivé
  bool get isValidation => statusCode == 422; // Formulaire invalide
  bool get isTooManyRequests => statusCode == 429; // Trop de tentatives

  // Première erreur d'un champ donné (ex : "email"), null s'il n'y en a pas
  String? firstErrorFor(String field) {
    final list = fieldErrors[field];
    return (list != null && list.isNotEmpty) ? list.first : null;
  }

  @override
  String toString() => message; // Permet d'afficher l'erreur directement
}