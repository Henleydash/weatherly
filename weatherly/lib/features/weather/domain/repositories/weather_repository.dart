import '../../../../core/error/failures.dart';
import '../entities/forecast_entity.dart';
import '../entities/weather_entity.dart';

abstract class WeatherRepository {
  /// Renvoie la météo courante d'une ville.
  /// Si le réseau est indisponible, retombe sur le cache local
  /// (Result.isFromCache = true) plutôt que d'échouer sèchement.
  Future<Result<WeatherEntity>> getCurrentWeather(String city);

  Future<Result<ForecastEntity>> getForecast(String city);

  /// Liste des villes sauvegardées par l'utilisateur (persistées en Hive).
  Future<List<String>> getSavedCities();
  Future<void> saveCity(String city);
  Future<void> removeCity(String city);

  /// Toutes les météos en cache, pour l'écran "villes suivies" hors-ligne.
  Future<List<WeatherEntity>> getCachedWeatherForSavedCities();
}
