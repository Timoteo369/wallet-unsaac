import 'package:http/http.dart' as http;
import '../../data/repositories/open_meteo_weather_repository.dart';
import '../../domain/repositories/weather_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import '../blocs/weather/weather_bloc.dart';
import '../blocs/weather/weather_event.dart';
import '../blocs/weather/weather_state.dart';

class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Clima de Cusco'),
          const SizedBox(height: 8),
          BlocBuilder<WeatherBloc, WeatherState>(
            builder: (context, state) {
              void request(WeatherEvent event) =>
                  context.read<WeatherBloc>().add(event);
              return switch (state) {
                WeatherInitial() => OutlinedButton(
                  onPressed: () => request(const WeatherRequested()),
                  child: const Text('Consultar clima'),
                ),
                WeatherLoading() => const LinearProgressIndicator(),
                WeatherReady(:final weather) => Column(
                  children: [
                    Text(
                      '${weather.temperatureC.toStringAsFixed(1)} °C · ${weather.condition}',
                    ),
                    Text('Viento: ${weather.windSpeedKmh} km/h'),
                    TextButton(
                      onPressed: () => request(const WeatherRequested()),
                      child: const Text('Actualizar'),
                    ),
                  ],
                ),
                WeatherFailure(:final message) => Column(
                  children: [
                    Text(message),
                    TextButton(
                      onPressed: () => request(const WeatherRetryRequested()),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              };
            },
          ),
        ],
      ),
    ),
  );
}

/// Limita el cliente y el bloc a la vida del panel financiero.
class WeatherPanel extends StatelessWidget {
  const WeatherPanel({super.key, this.repository, required this.child});
  final Widget child;
  final WeatherRepository? repository;

  @override
  Widget build(BuildContext context) => RepositoryProvider<http.Client>(
    create: (_) => http.Client(),
    dispose: (client) => client.close(),
    child: BlocProvider(
      create: (context) => WeatherBloc(
        repository:
            repository ??
            OpenMeteoWeatherRepository(client: context.read<http.Client>()),
      ),
      child: child,
    ),
  );
}
