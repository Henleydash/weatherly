import 'package:flutter/foundation.dart';
import '../../domain/entities/forecast_entity.dart';
import '../../domain/entities/weather_entity.dart';
import '../../domain/usecases/get_current_weather_usecase.dart';
import '../../domain/usecases/get_forecast_usecase.dart';
import '../../domain/usecases/manage_saved_cities_usecase.dart';

class WeatherProvider extends ChangeNotifier {
  final GetCurrentWeatherUseCase getCurrentWeatherUseCase;
  final GetForecastUseCase getForecastUseCase;
  final ManageSavedCitiesUseCase manageSavedCitiesUseCase;

  WeatherProvider({
    required this.getCurrentWeatherUseCase,
    required this.getForecastUseCase,
    required this.manageSavedCitiesUseCase,
  });

  // --- Home screen state ---
  WeatherEntity? currentWeather;
  bool isLoadingWeather = false;
  bool isFromCache = false;
  String? errorMessage;

  // --- Forecast screen state ---
  ForecastEntity? forecast;
  bool isLoadingForecast = false;
  bool forecastIsFromCache = false;
  String? forecastError;

  // --- Saved cities screen state ---
  List<String> savedCities = [];
  List<WeatherEntity> savedCitiesWeather = [];
  bool isLoadingSavedCities = false;

  String lastSearchedCity = 'Paris';

  Future<void> loadCurrentWeather(String city) async {
    isLoadingWeather = true;
    errorMessage = null;
    lastSearchedCity = city;
    notifyListeners();

    final result = await getCurrentWeatherUseCase(city);
    isLoadingWeather = false;

    if (result.isSuccess) {
      currentWeather = result.data;
      isFromCache = result.isFromCache;
      errorMessage = null;
    } else {
      errorMessage = result.failure?.message;
      // On garde d'afficher une éventuelle donnée déjà chargée plutôt que
      // de vider l'écran, sauf s'il n'y a jamais eu de donnée.
      if (result.data != null) {
        currentWeather = result.data;
        isFromCache = true;
      }
    }
    notifyListeners();
  }

  Future<void> loadForecast(String city) async {
    isLoadingForecast = true;
    forecastError = null;
    notifyListeners();

    final result = await getForecastUseCase(city);
    isLoadingForecast = false;

    if (result.isSuccess) {
      forecast = result.data;
      forecastIsFromCache = result.isFromCache;
      forecastError = null;
    } else {
      forecastError = result.failure?.message;
    }
    notifyListeners();
  }

  Future<void> loadSavedCities() async {
    isLoadingSavedCities = true;
    notifyListeners();
    savedCities = await manageSavedCitiesUseCase.getSavedCities();
    savedCitiesWeather = [];
    for (final city in savedCities) {
      final result = await getCurrentWeatherUseCase(city);
      if (result.data != null) savedCitiesWeather.add(result.data!);
    }
    isLoadingSavedCities = false;
    notifyListeners();
  }

  Future<void> addCurrentCityToSaved() async {
    if (currentWeather == null) return;
    await manageSavedCitiesUseCase.saveCity(currentWeather!.cityName);
    await loadSavedCities();
  }

  Future<void> removeSavedCity(String city) async {
    await manageSavedCitiesUseCase.removeCity(city);
    await loadSavedCities();
  }
}
