import '../../domain/entities/forecast_entity.dart';

class ForecastItemModel extends ForecastItemEntity {
  const ForecastItemModel({
    required super.dateTime,
    required super.temperature,
    required super.description,
    required super.icon,
  });

  factory ForecastItemModel.fromOpenWeatherJson(Map<String, dynamic> json) {
    final weatherList = json['weather'] as List;
    final weather = weatherList.isNotEmpty ? weatherList.first as Map<String, dynamic> : {};
    final main = json['main'] as Map<String, dynamic>;
    return ForecastItemModel(
      dateTime: DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000),
      temperature: (main['temp'] as num).toDouble(),
      description: (weather['description'] as String?) ?? '',
      icon: (weather['icon'] as String?) ?? '01d',
    );
  }

  Map<String, dynamic> toCacheJson() => {
        'dateTime': dateTime.toIso8601String(),
        'temperature': temperature,
        'description': description,
        'icon': icon,
      };

  factory ForecastItemModel.fromCacheJson(Map<String, dynamic> json) => ForecastItemModel(
        dateTime: DateTime.parse(json['dateTime'] as String),
        temperature: (json['temperature'] as num).toDouble(),
        description: json['description'] as String,
        icon: json['icon'] as String,
      );
}

class ForecastModel extends ForecastEntity {
  const ForecastModel({
    required super.cityName,
    required List<ForecastItemModel> super.items,
    required super.fetchedAt,
  });

  factory ForecastModel.fromOpenWeatherJson(String city, Map<String, dynamic> json) {
    final list = (json['list'] as List)
        // 1 point toutes les 3h -> on garde ~1 point par jour (8 * 3h = 24h)
        .asMap()
        .entries
        .where((e) => e.key % 8 == 0)
        .map((e) => ForecastItemModel.fromOpenWeatherJson(e.value as Map<String, dynamic>))
        .toList();
    return ForecastModel(cityName: city, items: list, fetchedAt: DateTime.now());
  }

  Map<String, dynamic> toCacheJson() => {
        'cityName': cityName,
        'items': items.map((e) => (e as ForecastItemModel).toCacheJson()).toList(),
        'fetchedAt': fetchedAt.toIso8601String(),
      };

  factory ForecastModel.fromCacheJson(Map<String, dynamic> json) => ForecastModel(
        cityName: json['cityName'] as String,
        items: (json['items'] as List)
            .map((e) => ForecastItemModel.fromCacheJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        fetchedAt: DateTime.parse(json['fetchedAt'] as String),
      );
}
