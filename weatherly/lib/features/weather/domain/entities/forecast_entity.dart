import 'package:equatable/equatable.dart';

class ForecastItemEntity extends Equatable {
  final DateTime dateTime;
  final double temperature;
  final String description;
  final String icon;

  const ForecastItemEntity({
    required this.dateTime,
    required this.temperature,
    required this.description,
    required this.icon,
  });

  @override
  List<Object?> get props => [dateTime, temperature, description];
}

class ForecastEntity extends Equatable {
  final String cityName;
  final List<ForecastItemEntity> items;
  final DateTime fetchedAt;

  const ForecastEntity({
    required this.cityName,
    required this.items,
    required this.fetchedAt,
  });

  @override
  List<Object?> get props => [cityName, items, fetchedAt];
}
