import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:weatherly/core/error/failures.dart';
import 'package:weatherly/features/weather/data/models/weather_model.dart';
import 'package:weatherly/features/weather/domain/repositories/weather_repository.dart';
import 'package:weatherly/features/weather/domain/usecases/get_current_weather_usecase.dart';

class MockWeatherRepository extends Mock implements WeatherRepository {}

void main() {
  late GetCurrentWeatherUseCase useCase;
  late MockWeatherRepository repository;

  setUp(() {
    repository = MockWeatherRepository();
    useCase = GetCurrentWeatherUseCase(repository);
  });

  test('retourne une ValidationFailure sans appeler le repository si la ville est vide', () async {
    final result = await useCase('   ');

    expect(result.isFailure, true);
    expect(result.failure, isA<ValidationFailure>());
    verifyNever(() => repository.getCurrentWeather(any()));
  });

  test('délègue au repository avec la ville "trimée" quand elle est valide', () async {
    final weather = WeatherModel(
      cityName: 'Lyon',
      country: 'FR',
      temperature: 18,
      feelsLike: 17,
      description: 'nuageux',
      icon: '03d',
      humidity: 60,
      windSpeed: 5,
      fetchedAt: DateTime.now(),
    );
    when(() => repository.getCurrentWeather('Lyon')).thenAnswer(
      (_) async => Result.success(weather),
    );

    final result = await useCase('  Lyon  ');

    expect(result.isSuccess, true);
    expect(result.data!.cityName, 'Lyon');
    verify(() => repository.getCurrentWeather('Lyon')).called(1);
  });
}
