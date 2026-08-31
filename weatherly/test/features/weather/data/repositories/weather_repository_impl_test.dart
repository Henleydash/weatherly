import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:weatherly/core/error/exceptions.dart';
import 'package:weatherly/core/error/failures.dart';
import 'package:weatherly/core/network/network_info.dart';
import 'package:weatherly/features/weather/data/datasources/weather_local_datasource.dart';
import 'package:weatherly/features/weather/data/datasources/weather_remote_datasource.dart';
import 'package:weatherly/features/weather/data/models/weather_model.dart';
import 'package:weatherly/features/weather/data/repositories/weather_repository_impl.dart';

class MockWeatherRemoteDataSource extends Mock implements WeatherRemoteDataSource {}

class MockWeatherLocalDataSource extends Mock implements WeatherLocalDataSource {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

void main() {
  late WeatherRepositoryImpl repository;
  late MockWeatherRemoteDataSource remote;
  late MockWeatherLocalDataSource local;
  late MockNetworkInfo networkInfo;

  final testWeather = WeatherModel(
    cityName: 'Paris',
    country: 'FR',
    temperature: 21.5,
    feelsLike: 20.0,
    description: 'ciel dégagé',
    icon: '01d',
    humidity: 55,
    windSpeed: 10,
    fetchedAt: DateTime(2026, 1, 1, 12),
  );

  setUp(() {
    remote = MockWeatherRemoteDataSource();
    local = MockWeatherLocalDataSource();
    networkInfo = MockNetworkInfo();
    repository = WeatherRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
      networkInfo: networkInfo,
    );
  });

  group('getCurrentWeather - en ligne', () {
    test('appelle l\'API et met en cache le résultat quand connecté', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);
      when(() => remote.getCurrentWeather('Paris')).thenAnswer((_) async => testWeather);
      when(() => local.cacheWeather('Paris', testWeather)).thenAnswer((_) async {});

      final result = await repository.getCurrentWeather('Paris');

      expect(result.isSuccess, true);
      expect(result.isFromCache, false);
      expect(result.data!.cityName, 'Paris');
      verify(() => local.cacheWeather('Paris', testWeather)).called(1);
    });
  });

  group('getCurrentWeather - mode hors-ligne', () {
    test('retombe sur le cache local quand pas de réseau', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => false);
      when(() => local.getCachedWeather('Paris')).thenAnswer((_) async => testWeather);

      final result = await repository.getCurrentWeather('Paris');

      expect(result.isSuccess, true);
      expect(result.isFromCache, true);
      expect(result.data!.cityName, 'Paris');
      verifyNever(() => remote.getCurrentWeather(any()));
    });

    test('retourne une NetworkFailure si hors-ligne et rien en cache', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => false);
      when(() => local.getCachedWeather('Atlantide')).thenAnswer((_) async => null);

      final result = await repository.getCurrentWeather('Atlantide');

      expect(result.isFailure, true);
      expect(result.failure, isA<NetworkFailure>());
    });

    test('retombe sur le cache si l\'API échoue alors que le réseau est "connecté"', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);
      when(() => remote.getCurrentWeather('Paris')).thenThrow(NetworkException());
      when(() => local.getCachedWeather('Paris')).thenAnswer((_) async => testWeather);

      final result = await repository.getCurrentWeather('Paris');

      expect(result.isSuccess, true);
      expect(result.isFromCache, true);
    });

    test('ne retombe pas sur le cache pour une ville introuvable (404)', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);
      when(() => remote.getCurrentWeather('Villimaginaire'))
          .thenThrow(ServerException(message: 'Ville introuvable.', statusCode: 404));

      final result = await repository.getCurrentWeather('Villimaginaire');

      expect(result.isFailure, true);
      expect(result.failure, isA<ServerFailure>());
      verifyNever(() => local.getCachedWeather(any()));
    });
  });

  group('saved cities', () {
    test('saveCity() délègue au datasource local', () async {
      when(() => local.saveCity('Lyon')).thenAnswer((_) async {});
      await repository.saveCity('Lyon');
      verify(() => local.saveCity('Lyon')).called(1);
    });

    test('getSavedCities() renvoie la liste du datasource local', () async {
      when(() => local.getSavedCities()).thenAnswer((_) async => ['Paris', 'Lyon']);
      final result = await repository.getSavedCities();
      expect(result, ['Paris', 'Lyon']);
    });
  });
}
