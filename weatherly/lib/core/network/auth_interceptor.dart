import 'package:dio/dio.dart';
import 'token_storage.dart';

/// Intercepteur Dio qui :
/// 1. Injecte automatiquement le header `Authorization: Bearer <token>`
///    sur chaque requête sortante.
/// 2. Intercepte les réponses 401 (token expiré), tente un refresh via
///    [onRefreshToken], puis rejoue la requête d'origine une seule fois.
///
/// NB: reqres.in (API de démo utilisée pour l'auth) ne fournit pas de vrai
/// refresh token. `onRefreshToken` est donc écrit de façon générique et
/// prêt à être branché sur un vrai endpoint `/auth/refresh` en production.
class AuthInterceptor extends Interceptor {
  final TokenStorage tokenStorage;
  final Dio dio;
  final Future<String?> Function(String? refreshToken) onRefreshToken;
  final void Function() onRefreshFailed;

  bool _isRefreshing = false;

  AuthInterceptor({
    required this.tokenStorage,
    required this.dio,
    required this.onRefreshToken,
    required this.onRefreshFailed,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra['requiresAuth'] != false) {
      final token = await tokenStorage.accessToken;
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final isUnauthorized = err.response?.statusCode == 401;
    final canRetry = err.requestOptions.extra['retried'] != true;

    if (isUnauthorized && canRetry && !_isRefreshing) {
      _isRefreshing = true;
      try {
        final refreshToken = await tokenStorage.refreshToken;
        final newAccessToken = await onRefreshToken(refreshToken);
        _isRefreshing = false;

        if (newAccessToken != null) {
          final retriedRequest = err.requestOptions;
          retriedRequest.extra['retried'] = true;
          retriedRequest.headers['Authorization'] = 'Bearer $newAccessToken';

          final response = await dio.fetch(retriedRequest);
          return handler.resolve(response);
        } else {
          onRefreshFailed();
        }
      } catch (_) {
        _isRefreshing = false;
        onRefreshFailed();
      }
    }

    handler.next(err);
  }
}
