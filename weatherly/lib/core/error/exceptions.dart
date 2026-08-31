/// Exceptions levées par la couche data (datasources).
/// Elles sont capturées par les repositories et transformées en [Failure].
class ServerException implements Exception {
  final String message;
  final int? statusCode;
  ServerException({this.message = 'Erreur serveur', this.statusCode});
}

class NetworkException implements Exception {
  final String message;
  NetworkException({this.message = 'Pas de connexion internet'});
}

class CacheException implements Exception {
  final String message;
  CacheException({this.message = 'Erreur de cache local'});
}

class UnauthorizedException implements Exception {
  final String message;
  UnauthorizedException({this.message = 'Session expirée, reconnecte-toi'});
}

class ValidationException implements Exception {
  final String message;
  ValidationException({required this.message});
}
