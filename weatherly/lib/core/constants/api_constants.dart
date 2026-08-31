/// Constantes de configuration des APIs.
///
/// - Auth: reqres.in -> API REST publique de test qui simule un vrai flux
///   JWT (login / register / refresh) et est couramment utilisée pour
///   valider une architecture d'authentification côté client.
/// - Data: OpenWeatherMap -> API météo réelle (nécessite une clé gratuite
///   sur https://openweathermap.org/api).
class ApiConstants {
  ApiConstants._();

  // --- Auth API (reqres.in) ---
  static const String authBaseUrl = 'https://reqres.in/api';
  static const String loginEndpoint = '/login';
  static const String registerEndpoint = '/register';

  // --- Weather API (OpenWeatherMap) ---
  static const String weatherBaseUrl = 'https://api.openweathermap.org/data/2.5';
  static const String geoBaseUrl = 'https://api.openweathermap.org/geo/1.0';

  /// À remplacer par ta propre clé, ou fournir via --dart-define=OWM_API_KEY=xxx
  static const String weatherApiKey = String.fromEnvironment(
    'OWM_API_KEY',
    defaultValue: 'YOUR_OPENWEATHERMAP_API_KEY',
  );

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
}
