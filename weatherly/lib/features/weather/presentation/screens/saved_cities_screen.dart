import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/weather_provider.dart';
import 'forecast_screen.dart';

/// Écran "villes suivies": persistées en Hive (savedCitiesBox) et dont la
/// météo est rechargée depuis l'API si en ligne, ou servie depuis le cache
/// si hors-ligne (voir WeatherRepositoryImpl / getCurrentWeatherUseCase).
class SavedCitiesScreen extends StatefulWidget {
  const SavedCitiesScreen({super.key});

  @override
  State<SavedCitiesScreen> createState() => _SavedCitiesScreenState();
}

class _SavedCitiesScreenState extends State<SavedCitiesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WeatherProvider>().loadSavedCities();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeatherProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Villes suivies')),
      body: provider.isLoadingSavedCities
          ? const Center(child: CircularProgressIndicator())
          : provider.savedCities.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      "Aucune ville suivie.\nAjoute-en une depuis l'écran d'accueil (bouton \"Suivre\").",
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: provider.loadSavedCities,
                  child: ListView.builder(
                    itemCount: provider.savedCities.length,
                    itemBuilder: (context, index) {
                      final city = provider.savedCities[index];
                      final weather = provider.savedCitiesWeather
                          .where((w) => w.cityName.toLowerCase() == city.toLowerCase())
                          .toList();
                      final w = weather.isNotEmpty ? weather.first : null;

                      return Dismissible(
                        key: ValueKey(city),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => provider.removeSavedCity(city),
                        child: ListTile(
                          leading: const Icon(Icons.location_city),
                          title: Text(city),
                          subtitle: w != null ? Text(w.description) : const Text('Chargement...'),
                          trailing: w != null
                              ? Text(
                                  '${w.temperature.round()}°C',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                )
                              : null,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => ForecastScreen(city: city)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
