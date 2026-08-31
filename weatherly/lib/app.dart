import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/di/service_locator.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/weather/presentation/providers/weather_provider.dart';
import 'features/weather/presentation/screens/home_screen.dart';

class WeatherlyApp extends StatelessWidget {
  const WeatherlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => getIt<AuthProvider>()..restoreSession(),
        ),
        ChangeNotifierProvider<WeatherProvider>(create: (_) => getIt<WeatherProvider>()),
      ],
      child: MaterialApp(
        title: 'Weatherly',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
        home: const AuthGate(),
      ),
    );
  }
}

/// Bascule automatiquement entre l'écran de connexion et l'écran principal
/// selon l'état de [AuthProvider] (persistant grâce au token stocké
/// localement au démarrage de l'app).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case AuthStatus.unknown:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case AuthStatus.authenticated:
        return const HomeScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}
