import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../constants/api_constants.dart';
import '../network/dio_client.dart';
import '../network/network_info.dart';
import '../network/token_storage.dart';

import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/get_current_user_usecase.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/register_usecase.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

import '../../features/weather/data/datasources/weather_local_datasource.dart';
import '../../features/weather/data/datasources/weather_remote_datasource.dart';
import '../../features/weather/data/repositories/weather_repository_impl.dart';
import '../../features/weather/domain/repositories/weather_repository.dart';
import '../../features/weather/domain/usecases/get_current_weather_usecase.dart';
import '../../features/weather/domain/usecases/get_forecast_usecase.dart';
import '../../features/weather/domain/usecases/manage_saved_cities_usecase.dart';
import '../../features/weather/presentation/providers/weather_provider.dart';

final getIt = GetIt.instance;

const _userBoxName = 'user_box';
const _weatherCacheBoxName = 'weather_cache_box';
const _forecastCacheBoxName = 'forecast_cache_box';
const _savedCitiesBoxName = 'saved_cities_box';

/// Initialise Hive + enregistre toutes les dépendances (DI) de l'app.
/// Appelé une seule fois dans `main()` avant `runApp`.
Future<void> setupServiceLocator() async {
  await Hive.initFlutter();
  final userBox = await Hive.openBox<Map>(_userBoxName);
  final weatherCacheBox = await Hive.openBox<Map>(_weatherCacheBoxName);
  final forecastCacheBox = await Hive.openBox<Map>(_forecastCacheBoxName);
  final savedCitiesBox = await Hive.openBox<String>(_savedCitiesBoxName);

  // --- Core ---
  getIt.registerLazySingleton<TokenStorage>(() => TokenStorage(const FlutterSecureStorage()));
  getIt.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(Connectivity()));

  getIt.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(tokenStorage: getIt(), userBox: userBox),
  );

  // Dio pour l'auth: pas besoin d'intercepteur de refresh sur lui-même,
  // mais on lui passe quand même le mécanisme pour rester générique.
  final authDio = DioClient.create(
    baseUrl: ApiConstants.authBaseUrl,
    tokenStorage: getIt(),
    // Pas de refresh nécessaire sur le client d'auth lui-même (il génère
    // les tokens), donc callback neutre.
    onRefreshToken: (refreshToken) => Future.value(null),
    onRefreshFailed: () {},
    withAuthInterceptor: false,
  );
  getIt.registerLazySingleton<AuthRemoteDataSource>(() => AuthRemoteDataSourceImpl(authDio));

  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerLazySingleton(() => LoginUseCase(getIt()));
  getIt.registerLazySingleton(() => RegisterUseCase(getIt()));
  getIt.registerLazySingleton(() => LogoutUseCase(getIt()));
  getIt.registerLazySingleton(() => GetCurrentUserUseCase(getIt()));

  getIt.registerFactory(
    () => AuthProvider(
      loginUseCase: getIt(),
      registerUseCase: getIt(),
      logoutUseCase: getIt(),
      getCurrentUserUseCase: getIt(),
    ),
  );

  // --- Weather feature ---
  getIt.registerLazySingleton<WeatherLocalDataSource>(
    () => WeatherLocalDataSourceImpl(
      weatherCacheBox: weatherCacheBox,
      forecastCacheBox: forecastCacheBox,
      savedCitiesBox: savedCitiesBox,
    ),
  );

  // Dio dédié à l'API météo, avec le même intercepteur de token (utile si
  // l'API météo est un jour remplacée par un backend perso protégé par JWT).
  final weatherDio = DioClient.create(
    baseUrl: ApiConstants.weatherBaseUrl,
    tokenStorage: getIt(),
    onRefreshToken: (refreshToken) =>
        getIt<AuthRemoteDataSource>().refreshToken(refreshToken),
    onRefreshFailed: () => getIt<AuthLocalDataSource>().clearSession(),
  );
  getIt.registerLazySingleton<WeatherRemoteDataSource>(
    () => WeatherRemoteDataSourceImpl(weatherDio),
  );

  getIt.registerLazySingleton<WeatherRepository>(
    () => WeatherRepositoryImpl(
      remoteDataSource: getIt(),
      localDataSource: getIt(),
      networkInfo: getIt(),
    ),
  );

  getIt.registerLazySingleton(() => GetCurrentWeatherUseCase(getIt()));
  getIt.registerLazySingleton(() => GetForecastUseCase(getIt()));
  getIt.registerLazySingleton(() => ManageSavedCitiesUseCase(getIt()));

  getIt.registerFactory(
    () => WeatherProvider(
      getCurrentWeatherUseCase: getIt(),
      getForecastUseCase: getIt(),
      manageSavedCitiesUseCase: getIt(),
    ),
  );
}
