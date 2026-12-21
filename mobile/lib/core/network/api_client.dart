import 'package:dio/dio.dart';
import '../config/api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

class ApiClient {
  final TokenStorage _tokenStorage;
  late final Dio _dio;

  void Function()? onUnauthorized;

  ApiClient(this._tokenStorage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStorage.read();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? data}) =>
      _send(() => _dio.post(path, data: data));

  Future<dynamic> put(String path, {Object? data}) =>
      _send(() => _dio.put(path, data: data));

  Future<dynamic> patch(String path, {Object? data}) =>
      _send(() => _dio.patch(path, data: data));

  Future<dynamic> delete(String path) => _send(() => _dio.delete(path));

  Future<dynamic> _send(Future<Response> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (e) {
      throw _toApiException(e);
    }
  }

  ApiException _toApiException(DioException e) {
    final status = e.response?.statusCode;
    final data = e.response?.data;

    if (e.response == null) {
      return ApiException(
        message: 'Impossible de joindre le serveur. Vérifiez votre connexion.',
      );
    }

    if (status == 401) onUnauthorized?.call();

    String message = 'Une erreur est survenue.';
    Map<String, List<String>> fieldErrors = {};

    if (data is Map<String, dynamic>) {
      if (data['message'] is String) message = data['message'];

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
