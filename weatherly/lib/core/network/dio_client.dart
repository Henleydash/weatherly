import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import 'auth_interceptor.dart';
import 'token_storage.dart';

/// Fabrique un client Dio par domaine (auth / weather) avec :
/// - timeouts
/// - intercepteur d'injection + refresh du token
/// - log interceptor en mode debug uniquement
class DioClient {
  static Dio create({
    required String baseUrl,
    required TokenStorage tokenStorage,
    required Future<String?> Function(String? refreshToken) onRefreshToken,
    required void Function() onRefreshFailed,
    bool withAuthInterceptor = true,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    if (withAuthInterceptor) {
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: tokenStorage,
          dio: dio,
          onRefreshToken: onRefreshToken,
          onRefreshFailed: onRefreshFailed,
        ),
      );
    }

    dio.interceptors.add(
      LogInterceptor(requestBody: false, responseBody: false, error: true),
    );

    return dio;
  }
}
