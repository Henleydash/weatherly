import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/weather_provider.dart';
import '../widgets/offline_banner.dart';
import '../widgets/weather_card.dart';
import 'forecast_screen.dart';
import 'saved_cities_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _cityController = TextEditingController(text: 'Paris');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WeatherProvider>().loadCurrentWeather(_cityController.text);
    });
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weatherProvider = context.watch<WeatherProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weatherly'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt),
            tooltip: 'Villes suivies',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SavedCitiesScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: auth.logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => weatherProvider.loadCurrentWeather(_cityController.text),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (auth.user != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('Bonjour, ${auth.user!.email}',
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityController,
                    decoration: const InputDecoration(
                      labelText: 'Rechercher une ville',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: weatherProvider.loadCurrentWeather,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => weatherProvider.loadCurrentWeather(_cityController.text),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (weatherProvider.isLoadingWeather)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (weatherProvider.currentWeather != null) ...[
              if (weatherProvider.isFromCache)
                OfflineBanner(cachedAt: weatherProvider.currentWeather!.fetchedAt),
              const SizedBox(height: 8),
              WeatherCard(weather: weatherProvider.currentWeather!),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Prévisions 5 jours'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ForecastScreen(city: weatherProvider.currentWeather!.cityName),
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.bookmark_add),
                    label: const Text('Suivre'),
                    onPressed: weatherProvider.addCurrentCityToSaved,
                  ),
                ],
              ),
            ] else if (weatherProvider.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 8),
                    Text(
                      weatherProvider.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
