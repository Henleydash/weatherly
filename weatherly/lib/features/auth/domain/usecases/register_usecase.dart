import '../../../../core/error/failures.dart';
import '../entities/user_entity.dart';
import '../repositories/auth_repository.dart';

class RegisterUseCase {
  final AuthRepository repository;
  RegisterUseCase(this.repository);

  Future<Result<UserEntity>> call({required String email, required String password}) {
    if (email.trim().isEmpty || !email.contains('@')) {
      return Future.value(const Result.failureResult(ValidationFailure('Email invalide.')));
    }
    if (password.length < 4) {
      return Future.value(
        const Result.failureResult(ValidationFailure('Mot de passe trop court (min 4 caractères).')),
      );
    }
    return repository.register(email: email.trim(), password: password);
  }
}
