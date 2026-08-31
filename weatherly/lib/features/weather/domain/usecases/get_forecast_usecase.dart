import '../../../../core/error/failures.dart';
import '../entities/forecast_entity.dart';
import '../repositories/weather_repository.dart';

class GetForecastUseCase {
  final WeatherRepository repository;
  GetForecastUseCase(this.repository);

  Future<Result<ForecastEntity>> call(String city) {
    if (city.trim().isEmpty) {
      return Future.value(const Result.failureResult(ValidationFailure('Ville requise.')));
    }
    return repository.getForecast(city.trim());
  }
}
