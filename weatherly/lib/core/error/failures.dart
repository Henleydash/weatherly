import 'package:equatable/equatable.dart';

/// Représente un échec métier, retourné par les repositories vers les
/// use cases / providers (jamais d'exception brute qui remonte à l'UI).
abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Erreur serveur, réessaie plus tard.']);
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Pas de connexion. Données en cache affichées si disponibles.',
  ]);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Aucune donnée en cache disponible.']);
}

class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Identifiants invalides.']);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message = 'Session expirée, reconnecte-toi.']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Result "à la Either" simplifié, sans dépendance à dartz, pour garder
/// des repositories lisibles: soit une Failure, soit une valeur.
class Result<T> {
  final T? data;
  final Failure? failure;
  final bool isFromCache;

  const Result.success(this.data, {this.isFromCache = false}) : failure = null;
  const Result.failureResult(this.failure, {this.data, this.isFromCache = false});

  bool get isSuccess => failure == null;
  bool get isFailure => failure != null;
}
