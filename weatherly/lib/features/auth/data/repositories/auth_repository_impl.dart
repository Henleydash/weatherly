import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Result<UserEntity>> login({required String email, required String password}) async {
    if (!await networkInfo.isConnected) {
      return const Result.failureResult(NetworkFailure('Pas de connexion internet.'));
    }
    try {
      final result = await remoteDataSource.login(email: email, password: password);
      await localDataSource.saveSession(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        user: result.user,
      );
      return Result.success(result.user);
    } on NetworkException {
      return const Result.failureResult(NetworkFailure());
    } on ServerException catch (e) {
      final failure = e.statusCode == 400 ? AuthFailure(e.message) : ServerFailure(e.message);
      return Result.failureResult(failure);
    } on CacheException catch (e) {
      return Result.failureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<Result<UserEntity>> register({required String email, required String password}) async {
    if (!await networkInfo.isConnected) {
      return const Result.failureResult(NetworkFailure('Pas de connexion internet.'));
    }
    try {
      final result = await remoteDataSource.register(email: email, password: password);
      await localDataSource.saveSession(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        user: result.user,
      );
      return Result.success(result.user);
    } on NetworkException {
      return const Result.failureResult(NetworkFailure());
    } on ServerException catch (e) {
      final failure = e.statusCode == 400 ? AuthFailure(e.message) : ServerFailure(e.message);
      return Result.failureResult(failure);
    } on CacheException catch (e) {
      return Result.failureResult(CacheFailure(e.message));
    }
  }

  @override
  Future<void> logout() => localDataSource.clearSession();

  @override
  Future<UserEntity?> getCachedUser() async {
    final UserModel? user = await localDataSource.getCachedUser();
    return user;
  }

  @override
  Future<bool> get isLoggedIn async => (await localDataSource.getCachedUser()) != null;
}
