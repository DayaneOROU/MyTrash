import 'package:dio/dio.dart'; // Bibliothèque HTTP
import '../config/api_config.dart'; // Adresse de l'API
import 'api_exception.dart'; // Nos erreurs propres
import 'token_storage.dart'; // Stockage du token

// Client unique utilisé par tous les services de l'application
class ApiClient {
  final TokenStorage _tokenStorage; // Pour récupérer le token
  late final Dio _dio; // Le client Dio configuré

  // Appelé quand l'API répond 401 (session expirée) : l'AuthProvider s'y branchera
  void Function()? onUnauthorized;

  ApiClient(this._tokenStorage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl, // Préfixe commun à toutes les routes
        connectTimeout: const Duration(seconds: 15), // Délai max de connexion
        receiveTimeout: const Duration(seconds: 15), // Délai max de réponse
        headers: {
          'Accept': 'application/json', // Force Laravel à répondre en JSON
          'Content-Type': 'application/json', // On envoie du JSON
        },
      ),
    );

    // Intercepteur : s'exécute automatiquement avant chaque requête
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.read(); // Lit le token stocké
          if (token != null) {
            // Ajoute "Authorization: Bearer <token>" à la requête
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options); // Continue l'envoi de la requête
        },
      ),
    );
  }

  // GET : lecture de données
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query));

  // POST : création / actions
  Future<dynamic> post(String path, {Object? data}) =>
      _send(() => _dio.post(path, data: data));

  // PUT : modification
  Future<dynamic> put(String path, {Object? data}) =>
      _send(() => _dio.put(path, data: data));

  // PATCH : modification partielle
  Future<dynamic> patch(String path, {Object? data}) =>
      _send(() => _dio.patch(path, data: data));

  // DELETE : suppression
  Future<dynamic> delete(String path) => _send(() => _dio.delete(path));

  // Exécute la requête et transforme toute erreur en ApiException
  Future<dynamic> _send(Future<Response> Function() request) async {
    try {
      final response = await request(); // Envoie la requête
      return response.data; // Renvoie le JSON déjà décodé (Map ou List)
    } on DioException catch (e) {
      throw _toApiException(e); // Convertit l'erreur Dio en erreur lisible
    }
  }

  // Traduit une DioException en ApiException avec un message adapté
  ApiException _toApiException(DioException e) {
    final status = e.response?.statusCode; // Code HTTP (null si pas de réponse)
    final data = e.response?.data; // Corps de la réponse d'erreur

    // Pas de réponse du tout : coupure réseau ou serveur éteint
    if (e.response == null) {
      return ApiException(
        message: 'Impossible de joindre le serveur. Vérifiez votre connexion.',
      );
    }

    // 401 : on prévient l'application pour qu'elle déconnecte l'utilisateur
    if (status == 401) onUnauthorized?.call();

    // Message envoyé par Laravel (champ "message"), sinon message par défaut
    String message = 'Une erreur est survenue.';
    Map<String, List<String>> fieldErrors = {};

    if (data is Map<String, dynamic>) {
      if (data['message'] is String) message = data['message'];

      // Laravel renvoie les erreurs de validation dans "errors"
      if (data['errors'] is Map) {
        (data['errors'] as Map).forEach((key, value) {
          fieldErrors[key.toString()] =
              (value as List).map((v) => v.toString()).toList();
        });
      }
    }

    return ApiException(
      statusCode: status,
      message: message,
      fieldErrors: fieldErrors,
    );
  }
}
