import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/forecast_entity.dart';
import '../../domain/entities/weather_entity.dart';
import '../../domain/repositories/weather_repository.dart';
import '../datasources/weather_local_datasource.dart';
import '../datasources/weather_remote_datasource.dart';

/// Stratégie "online-first, cache fallback":
/// 1. Si connecté -> appel API, on met à jour le cache, on retourne la donnée fraîche.
/// 2. Si pas connecté OU si l'appel API échoue -> on sert le cache local
///    avec `isFromCache: true` pour que l'UI puisse afficher un bandeau
///    "mode hors-ligne / données datées de ...".
/// 3. Si ni réseau ni cache -> Failure explicite.
class WeatherRepositoryImpl implements WeatherRepository {
  final WeatherRemoteDataSource remoteDataSource;
  final WeatherLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  WeatherRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Result<WeatherEntity>> getCurrentWeather(String city) async {
    final isConnected = await networkInfo.isConnected;

    if (isConnected) {
      try {
        final weather = await remoteDataSource.getCurrentWeather(city);
        await localDataSource.cacheWeather(city, weather);
        return Result.success(weather);
      } on NetworkException {
        return _fallbackToCache(city);
      } on ServerException catch (e) {
        // Ex: ville introuvable (404) -> pas la peine de tenter le cache,
        // c'est une vraie erreur métier, pas un problème réseau.
        if (e.statusCode == 404) {
          return Result.failureResult(ServerFailure(e.message));
        }
        return _fallbackToCache(city, serverMessage: e.message);
      }
    } else {
      return _fallbackToCache(city);
    }
  }

  Future<Result<WeatherEntity>> _fallbackToCache(String city, {String? serverMessage}) async {
    final cached = await localDataSource.getCachedWeather(city);
    if (cached != null) {
      return Result.success(cached, isFromCache: true);
    }
    return Result.failureResult(
      serverMessage != null ? ServerFailure(serverMessage) : const NetworkFailure(),
    );
  }

  @override
  Future<Result<ForecastEntity>> getForecast(String city) async {
    final isConnected = await networkInfo.isConnected;

    if (isConnected) {
      try {
        final forecast = await remoteDataSource.getForecast(city);
        await localDataSource.cacheForecast(city, forecast);
        return Result.success(forecast);
      } on NetworkException {
        return _fallbackForecastToCache(city);
      } on ServerException catch (e) {
        if (e.statusCode == 404) {
          return Result.failureResult(ServerFailure(e.message));
        }
        return _fallbackForecastToCache(city, serverMessage: e.message);
      }
    } else {
      return _fallbackForecastToCache(city);
    }
  }

  Future<Result<ForecastEntity>> _fallbackForecastToCache(
    String city, {
    String? serverMessage,
  }) async {
    final cached = await localDataSource.getCachedForecast(city);
    if (cached != null) {
      return Result.success(cached, isFromCache: true);
    }
    return Result.failureResult(
      serverMessage != null ? ServerFailure(serverMessage) : const NetworkFailure(),
    );
  }

  @override
  Future<List<String>> getSavedCities() => localDataSource.getSavedCities();

  @override
  Future<void> saveCity(String city) => localDataSource.saveCity(city);

  @override
  Future<void> removeCity(String city) => localDataSource.removeCity(city);

  @override
  Future<List<WeatherEntity>> getCachedWeatherForSavedCities() async {
    final cities = await getSavedCities();
    final all = await localDataSource.getAllCachedWeather();
    return all.where((w) => cities.any((c) => c.toLowerCase() == w.cityName.toLowerCase())).toList();
  }
}
