import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../models/forecast_model.dart';
import '../models/weather_model.dart';

abstract class WeatherRemoteDataSource {
  Future<WeatherModel> getCurrentWeather(String city);
  Future<ForecastModel> getForecast(String city);
}

class WeatherRemoteDataSourceImpl implements WeatherRemoteDataSource {
  final Dio dio;
  WeatherRemoteDataSourceImpl(this.dio);

  Map<String, dynamic> get _defaultParams => {
        'appid': ApiConstants.weatherApiKey,
        'units': 'metric',
        'lang': 'fr',
      };

  @override
  Future<WeatherModel> getCurrentWeather(String city) async {
    try {
      final response = await dio.get(
        '/weather',
        queryParameters: {'q': city, ..._defaultParams},
        options: Options(extra: {'requiresAuth': false}),
      );
      return WeatherModel.fromOpenWeatherJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(e, city);
    }
  }

  @override
  Future<ForecastModel> getForecast(String city) async {
    try {
      final response = await dio.get(
        '/forecast',
        queryParameters: {'q': city, ..._defaultParams},
        options: Options(extra: {'requiresAuth': false}),
      );
      return ForecastModel.fromOpenWeatherJson(city, response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(e, city);
    }
  }

  Exception _mapError(DioException e, String city) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return NetworkException();
    }
    if (e.response?.statusCode == 404) {
      return ServerException(message: 'Ville "$city" introuvable.', statusCode: 404);
    }
    if (e.response?.statusCode == 401) {
      return ServerException(
        message: 'Clé API météo invalide ou manquante (voir README).',
        statusCode: 401,
      );
    }
    return ServerException(message: 'Erreur serveur météo.', statusCode: e.response?.statusCode);
  }
}
