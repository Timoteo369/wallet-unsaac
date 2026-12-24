import '../../data/preferences_weather_cache.dart';
import '../../domain/entities/weather.dart';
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
                WeatherReady(:final weather) => _reading(weather, request),
                WeatherStale(:final weather, :final reason) => _reading(
                  weather,
                  request,
                  error: reason.message,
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
  Widget _reading(
    Weather weather,
    void Function(WeatherEvent) request, {
    String? error,
  }) {
    final time = weather.observedAt
        .toIso8601String()
        .substring(0, 16)
        .replaceFirst('T', ' ');
    return Column(
      children: [
        if (error != null) ...[
          const Text(
            'Desactualizado · Último clima guardado',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(error),
        ],
        Text(
          '${weather.temperatureC.toStringAsFixed(1)} °C · ${weather.condition}',
        ),
        Text('Viento: ${weather.windSpeedKmh} km/h'),
        Text('Observación: $time (Cusco)'),
        TextButton(
          onPressed: () => request(
            error == null
                ? const WeatherRequested()
                : const WeatherRetryRequested(),
          ),
          child: Text(error == null ? 'Actualizar' : 'Reintentar'),
        ),
      ],
    );
  }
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
        cache: PreferencesWeatherCache(),
        repository:
            repository ??
            OpenMeteoWeatherRepository(client: context.read<http.Client>()),
      ),
      child: child,
    ),
  );
}
