import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/user_model.dart';

/// Résultat brut d'un login/register: token + utilisateur reconstitué.
class AuthResult {
  final String accessToken;
  final String? refreshToken;
  final UserModel user;
  AuthResult({required this.accessToken, this.refreshToken, required this.user});
}

abstract class AuthRemoteDataSource {
  Future<AuthResult> login({required String email, required String password});
  Future<AuthResult> register({required String email, required String password});

  /// Utilisé par l'AuthInterceptor pour rafraîchir un token expiré.
  Future<String?> refreshToken(String? refreshToken);
}

/// Implémentation contre reqres.in (API de test publique qui simule un
/// vrai flux JWT: POST /login et /register renvoient un `token`).
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio dio;
  AuthRemoteDataSourceImpl(this.dio);

  @override
  Future<AuthResult> login({required String email, required String password}) async {
    try {
      final response = await dio.post(
        ApiConstants.loginEndpoint,
        data: {'email': email, 'password': password},
        options: Options(extra: {'requiresAuth': false}),
      );
      final token = response.data['token'] as String;
      return AuthResult(
        accessToken: token,
        // reqres.in ne fournit pas de refresh token réel: on simule en
        // réutilisant le token, prêt à être remplacé par un vrai backend.
        refreshToken: token,
        user: UserModel(id: email, email: email),
      );
    } on DioException catch (e) {
      throw _mapDioError(e, defaultMessage: 'Email ou mot de passe incorrect.');
    }
  }

  @override
  Future<AuthResult> register({required String email, required String password}) async {
    try {
      final response = await dio.post(
        ApiConstants.registerEndpoint,
        data: {'email': email, 'password': password},
        options: Options(extra: {'requiresAuth': false}),
      );
      final token = response.data['token'] as String;
      final id = response.data['id'].toString();
      return AuthResult(
        accessToken: token,
        refreshToken: token,
        user: UserModel(id: id, email: email),
      );
    } on DioException catch (e) {
      throw _mapDioError(e, defaultMessage: 'Impossible de créer le compte.');
    }
  }

  @override
  Future<String?> refreshToken(String? refreshToken) async {
    if (refreshToken == null) return null;
    try {
      // reqres.in n'a pas d'endpoint /refresh dédié: on rejoue un login
      // "silencieux" pour illustrer le mécanisme (à remplacer par un vrai
      // POST /auth/refresh sur un backend qui gère de vrais refresh tokens).
      final response = await dio.post(
        ApiConstants.loginEndpoint,
        data: {'email': 'eve.holt@reqres.in', 'password': 'cityslicka'},
        options: Options(extra: {'requiresAuth': false}),
      );
      return response.data['token'] as String;
    } on DioException {
      return null;
    }
  }

  ServerException _mapDioError(DioException e, {required String defaultMessage}) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      throw NetworkException();
    }
    final status = e.response?.statusCode;
    final serverMessage = e.response?.data is Map ? e.response?.data['error'] as String? : null;
    return ServerException(message: serverMessage ?? defaultMessage, statusCode: status);
  }
}
