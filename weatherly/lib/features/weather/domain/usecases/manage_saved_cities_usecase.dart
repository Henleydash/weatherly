import '../repositories/weather_repository.dart';

/// Regroupe les opérations CRUD sur la liste des villes suivies.
class ManageSavedCitiesUseCase {
  final WeatherRepository repository;
  ManageSavedCitiesUseCase(this.repository);

  Future<List<String>> getSavedCities() => repository.getSavedCities();
  Future<void> saveCity(String city) => repository.saveCity(city);
  Future<void> removeCity(String city) => repository.removeCity(city);
}
