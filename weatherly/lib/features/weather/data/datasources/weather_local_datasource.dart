import 'package:hive/hive.dart';
import '../../../../core/error/exceptions.dart';
import '../models/forecast_model.dart';
import '../models/weather_model.dart';

abstract class WeatherLocalDataSource {
  Future<void> cacheWeather(String city, WeatherModel weather);
  Future<WeatherModel?> getCachedWeather(String city);
  Future<List<WeatherModel>> getAllCachedWeather();

  Future<void> cacheForecast(String city, ForecastModel forecast);
  Future<ForecastModel?> getCachedForecast(String city);

  Future<List<String>> getSavedCities();
  Future<void> saveCity(String city);
  Future<void> removeCity(String city);
}

/// Deux box Hive:
/// - `weatherCacheBox`: clé = nom de ville (lowercase) -> JSON météo/forecast
/// - `savedCitiesBox`: liste des villes suivies par l'utilisateur
class WeatherLocalDataSourceImpl implements WeatherLocalDataSource {
  final Box<Map> weatherCacheBox;
  final Box<Map> forecastCacheBox;
  final Box<String> savedCitiesBox;

  WeatherLocalDataSourceImpl({
    required this.weatherCacheBox,
    required this.forecastCacheBox,
    required this.savedCitiesBox,
  });

  String _key(String city) => city.trim().toLowerCase();

  @override
  Future<void> cacheWeather(String city, WeatherModel weather) async {
    try {
      await weatherCacheBox.put(_key(city), weather.toCacheJson());
    } catch (_) {
      throw CacheException(message: 'Impossible de mettre en cache la météo.');
    }
  }

  @override
  Future<WeatherModel?> getCachedWeather(String city) async {
    final raw = weatherCacheBox.get(_key(city));
    if (raw == null) return null;
    return WeatherModel.fromCacheJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<List<WeatherModel>> getAllCachedWeather() async {
    return weatherCacheBox.values
        .map((raw) => WeatherModel.fromCacheJson(Map<String, dynamic>.from(raw)))
        .toList();
  }

  @override
  Future<void> cacheForecast(String city, ForecastModel forecast) async {
    try {
      await forecastCacheBox.put(_key(city), forecast.toCacheJson());
    } catch (_) {
      throw CacheException(message: 'Impossible de mettre en cache les prévisions.');
    }
  }

  @override
  Future<ForecastModel?> getCachedForecast(String city) async {
    final raw = forecastCacheBox.get(_key(city));
    if (raw == null) return null;
    return ForecastModel.fromCacheJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<List<String>> getSavedCities() async => savedCitiesBox.values.toList();

  @override
  Future<void> saveCity(String city) async {
    final normalized = city.trim();
    if (!savedCitiesBox.values.contains(normalized)) {
      await savedCitiesBox.add(normalized);
    }
  }

  @override
  Future<void> removeCity(String city) async {
    final key = savedCitiesBox.keys.firstWhere(
      (k) => savedCitiesBox.get(k) == city,
      orElse: () => null,
    );
    if (key != null) await savedCitiesBox.delete(key);
  }
}
