import '../../domain/entities/weather_entity.dart';

class WeatherModel extends WeatherEntity {
  const WeatherModel({
    required super.cityName,
    required super.country,
    required super.temperature,
    required super.feelsLike,
    required super.description,
    required super.icon,
    required super.humidity,
    required super.windSpeed,
    required super.fetchedAt,
  });

  /// Parsing de la réponse OpenWeatherMap `/weather`.
  factory WeatherModel.fromOpenWeatherJson(Map<String, dynamic> json) {
    final weatherList = json['weather'] as List;
    final weather = weatherList.isNotEmpty ? weatherList.first as Map<String, dynamic> : {};
    final main = json['main'] as Map<String, dynamic>;
    final wind = json['wind'] as Map<String, dynamic>? ?? {};
    final sys = json['sys'] as Map<String, dynamic>? ?? {};

    return WeatherModel(
      cityName: json['name'] as String? ?? '',
      country: sys['country'] as String? ?? '',
      temperature: (main['temp'] as num).toDouble(),
      feelsLike: (main['feels_like'] as num).toDouble(),
      description: (weather['description'] as String?) ?? '',
      icon: (weather['icon'] as String?) ?? '01d',
      humidity: (main['humidity'] as num?)?.toInt() ?? 0,
      windSpeed: (wind['speed'] as num?)?.toDouble() ?? 0,
      fetchedAt: DateTime.now(),
    );
  }

  /// Pour la persistance Hive (Map simple, pas besoin de TypeAdapter généré).
  Map<String, dynamic> toCacheJson() => {
        'cityName': cityName,
        'country': country,
        'temperature': temperature,
        'feelsLike': feelsLike,
        'description': description,
        'icon': icon,
        'humidity': humidity,
        'windSpeed': windSpeed,
        'fetchedAt': fetchedAt.toIso8601String(),
      };

  factory WeatherModel.fromCacheJson(Map<String, dynamic> json) => WeatherModel(
        cityName: json['cityName'] as String,
        country: json['country'] as String,
        temperature: (json['temperature'] as num).toDouble(),
        feelsLike: (json['feelsLike'] as num).toDouble(),
        description: json['description'] as String,
        icon: json['icon'] as String,
        humidity: (json['humidity'] as num).toInt(),
        windSpeed: (json['windSpeed'] as num).toDouble(),
        fetchedAt: DateTime.parse(json['fetchedAt'] as String),
      );
}
