import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/data/preferences_weather_cache.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';
import 'package:wallet_unsaac/features/weather/presentation/widgets/weather_card.dart';
import 'fake_weather_repository.dart';

void main() {
  final preferences = SharedPreferencesAsync();
  setUp(() => preferences.remove(PreferencesWeatherCache.key));
  Future<WeatherState> query(int status, {String body = '{}'}) async {
    final client = MockClient((request) async {
      if (status == 0) throw http.ClientException('offline');
      return http.Response(body, status);
    });
    final bloc = WeatherBloc(
      repository: OpenMeteoWeatherRepository(
        client: client,
        retryDelay: Duration.zero,
      ),
      cache: PreferencesWeatherCache(),
    );
    final result = bloc.stream.firstWhere((s) => s is! WeatherLoading);
    bloc.add(const WeatherRequested());
    final state = await result;
    await bloc.close();
    client.close();
    return state;
  }

  const valid =
      '{"current":{"temperature_2m":21,"wind_speed_10m":7.3,"weather_code":51,"time":"2026-12-24T14:00"},"extra":"privado"}';

  test('Sin red ni datos previos se conserva el fallo de red', () async {
    final state = await query(0) as WeatherFailure;
    expect(state.reason, WeatherFailureReason.network);
  });
  test(
    'La caché sobrevive a otro bloc y solo guarda campos de clima',
    () async {
      final current = await query(200, body: valid) as WeatherReady;
      final saved = await preferences.getString(PreferencesWeatherCache.key);
      expect(
        (jsonDecode(saved!) as Map).keys,
        unorderedEquals([
          'temperature_2m',
          'wind_speed_10m',
          'weather_code',
          'time',
        ]),
      );
      final stale = await query(0) as WeatherStale;
      expect(stale.weather, current.weather);
      expect(stale.reason, WeatherFailureReason.network);
    },
  );
  test('JSON incorrecto y 401 conservan la última respuesta válida', () async {
    await query(200, body: valid);
    expect(await query(200), isA<WeatherFailure>());
    expect(await query(401), isA<WeatherFailure>());
    expect((await query(503) as WeatherStale).weather.temperatureC, 21);
  });
  test('La respuesta válida más reciente reemplaza a la anterior', () async {
    await query(200, body: valid);
    await query(200, body: valid.replaceFirst('21', '16'));
    expect((await query(0) as WeatherStale).weather.temperatureC, 16);
  });
  for (final raw in ['{', '{}', valid]) {
    test('Caché inválida: $raw', () async {
      await preferences.setString(PreferencesWeatherCache.key, raw);
      expect(await query(0), isA<WeatherFailure>());
    });
  }
  testWidgets('Reintentar con red reemplaza la marca y el dato guardado', (
    tester,
  ) async {
    final repo = FakeWeatherRepository()..offline = true;
    await tester.runAsync(() async {
      await query(200, body: valid);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider(
            create: (_) =>
                WeatherBloc(repository: repo, cache: PreferencesWeatherCache()),
            child: const WeatherCard(),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Consultar clima'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Desactualizado'), findsOneWidget);
    expect(find.textContaining('21.0 °C'), findsOneWidget);
    expect(find.textContaining('2026-12-24 14:00'), findsOneWidget);
    repo.offline = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Desactualizado'), findsNothing);
    expect(find.textContaining('17.0 °C'), findsOneWidget);
    expect((await PreferencesWeatherCache().read())?.temperatureC, 17);
    expect(repo.calls, 2);
  });
}
