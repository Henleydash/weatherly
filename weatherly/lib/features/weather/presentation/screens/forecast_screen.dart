import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/weather_provider.dart';
import '../widgets/offline_banner.dart';

class ForecastScreen extends StatefulWidget {
  final String city;
  const ForecastScreen({super.key, required this.city});

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WeatherProvider>().loadForecast(widget.city);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<WeatherProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('Prévisions — ${widget.city}')),
      body: Builder(
        builder: (_) {
          if (provider.isLoadingForecast) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.forecastError != null && provider.forecast == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  provider.forecastError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }
          final forecast = provider.forecast;
          if (forecast == null) return const SizedBox.shrink();

          return Column(
            children: [
              if (provider.forecastIsFromCache) OfflineBanner(cachedAt: forecast.fetchedAt),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: forecast.items.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final item = forecast.items[index];
                    return ListTile(
                      leading: Image.network(
                        'https://openweathermap.org/img/wn/${item.icon}.png',
                        width: 40,
                        errorBuilder: (_, __, ___) => const Icon(Icons.cloud),
                      ),
                      title: Text(DateFormat('EEEE dd MMMM', 'fr_FR').format(item.dateTime)),
                      subtitle: Text(item.description),
                      trailing: Text(
                        '${item.temperature.round()}°C',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
