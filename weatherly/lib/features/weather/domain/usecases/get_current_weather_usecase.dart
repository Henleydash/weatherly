import '../../../../core/error/failures.dart';
import '../entities/weather_entity.dart';
import '../repositories/weather_repository.dart';

class GetCurrentWeatherUseCase {
  final WeatherRepository repository;
  GetCurrentWeatherUseCase(this.repository);

  Future<Result<WeatherEntity>> call(String city) {
    if (city.trim().isEmpty) {
      return Future.value(const Result.failureResult(ValidationFailure('Ville requise.')));
    }
    return repository.getCurrentWeather(city.trim());
  }
}
