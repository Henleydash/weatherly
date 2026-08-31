import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;
  LoginUseCase(this.repository);

  Future<Result<UserEntity>> call({required String email, required String password}) {
    if (email.trim().isEmpty || !email.contains('@')) {
      return Future.value(const Result.failureResult(ValidationFailure('Email invalide.')));
    }
    if (password.length < 4) {
      return Future.value(
        const Result.failureResult(ValidationFailure('Mot de passe trop court (min 4 caractères).')),
      );
    }
    return repository.login(email: email.trim(), password: password);
  }
}
