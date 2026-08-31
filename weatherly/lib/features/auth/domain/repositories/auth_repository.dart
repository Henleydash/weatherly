import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Result<UserEntity>> login({required String email, required String password});
  Future<Result<UserEntity>> register({required String email, required String password});
  Future<void> logout();

  /// Utilisateur restauré depuis le stockage local au démarrage de l'app
  /// (permet de rester connecté entre deux sessions).
  Future<UserEntity?> getCachedUser();

  Future<bool> get isLoggedIn;
}
