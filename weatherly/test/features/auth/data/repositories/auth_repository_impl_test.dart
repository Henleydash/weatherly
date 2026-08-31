import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:weatherly/core/error/exceptions.dart';
import 'package:weatherly/core/error/failures.dart';
import 'package:weatherly/core/network/network_info.dart';
import 'package:weatherly/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:weatherly/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:weatherly/features/auth/data/models/user_model.dart';
import 'package:weatherly/features/auth/data/repositories/auth_repository_impl.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockAuthLocalDataSource extends Mock implements AuthLocalDataSource {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late AuthRepositoryImpl repository;
  late MockAuthRemoteDataSource remote;
  late MockAuthLocalDataSource local;
  late MockNetworkInfo networkInfo;

  const testEmail = 'eve.holt@reqres.in';
  const testPassword = 'cityslicka';
  final testUser = UserModel(id: testEmail, email: testEmail);

  setUp(() {
    remote = MockAuthRemoteDataSource();
    local = MockAuthLocalDataSource();
    networkInfo = MockNetworkInfo();
    repository = AuthRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
      networkInfo: networkInfo,
    );

    registerFallbackValue(testUser);
  });

  group('login', () {
    test('retourne un UserEntity et sauvegarde la session quand la requête réussit', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);
      when(() => remote.login(email: testEmail, password: testPassword)).thenAnswer(
        (_) async => AuthResult(accessToken: 'token123', refreshToken: 'token123', user: testUser),
      );
      when(() => local.saveSession(
            accessToken: any(named: 'accessToken'),
            refreshToken: any(named: 'refreshToken'),
            user: any(named: 'user'),
          )).thenAnswer((_) async {});

      final result = await repository.login(email: testEmail, password: testPassword);

      expect(result.isSuccess, true);
      expect(result.data, testUser);
      verify(() => local.saveSession(
            accessToken: 'token123',
            refreshToken: 'token123',
            user: testUser,
          )).called(1);
    });

    test('retourne une NetworkFailure quand il n\'y a pas de connexion', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => false);

      final result = await repository.login(email: testEmail, password: testPassword);

      expect(result.isFailure, true);
      expect(result.failure, isA<NetworkFailure>());
      verifyNever(() => remote.login(email: any(named: 'email'), password: any(named: 'password')));
    });

    test('retourne une AuthFailure quand les identifiants sont invalides (400)', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);
      when(() => remote.login(email: testEmail, password: testPassword)).thenThrow(
        ServerException(message: 'Email ou mot de passe incorrect.', statusCode: 400),
      );

      final result = await repository.login(email: testEmail, password: testPassword);

      expect(result.isFailure, true);
      expect(result.failure, isA<AuthFailure>());
      expect(result.failure!.message, 'Email ou mot de passe incorrect.');
    });
  });

  group('logout / session', () {
    test('logout() délègue au datasource local', () async {
      when(() => local.clearSession()).thenAnswer((_) async {});
      await repository.logout();
      verify(() => local.clearSession()).called(1);
    });

    test('getCachedUser() renvoie null si aucune session locale', () async {
      when(() => local.getCachedUser()).thenAnswer((_) async => null);
      final result = await repository.getCachedUser();
      expect(result, isNull);
    });

    test('isLoggedIn est true si un utilisateur est en cache', () async {
      when(() => local.getCachedUser()).thenAnswer((_) async => testUser);
      final result = await repository.isLoggedIn;
      expect(result, true);
    });
  });
}
