import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

const body =
    '{"current":{"temperature_2m":17,"wind_speed_10m":4.5,"weather_code":61,"time":"2026-11-28T09:30"}}';

void main() {
  var calls = 0;
  setUp(() => calls = 0);
  OpenMeteoWeatherRepository repo(Future<http.Response> Function() respond) =>
      OpenMeteoWeatherRepository(
        client: MockClient((request) {
          calls++;
          expect(request.url.path, '/v1/forecast');
          expect(request.url.queryParameters['timezone'], 'America/Lima');
          expect(request.headers['Accept'], 'application/json');
          return respond();
        }),
        retryDelay: Duration.zero,
      );

  test('500 y luego 200 transforma los datos de Cusco', () async {
    final result = await repo(
      () async =>
          calls == 1 ? http.Response('', 500) : http.Response(body, 200),
    ).fetchCurrentWeather();
    expect(result.temperatureC, 17);
    expect(result.windSpeedKmh, 4.5);
    expect(result.condition, 'Lluvia');
    expect(result.observedAt, DateTime(2026, 11, 28, 9, 30));
    expect(calls, 2);
  });
  for (final (name, respond, reason, count) in [
    (
      '401',
      () async => http.Response('', 401),
      WeatherFailureReason.unauthorized,
      1,
    ),
    (
      '404',
      () async => http.Response('', 404),
      WeatherFailureReason.notFound,
      1,
    ),
    ('503', () async => http.Response('', 503), WeatherFailureReason.server, 2),
    (
      'JSON',
      () async => http.Response('{', 200),
      WeatherFailureReason.invalidResponse,
      1,
    ),
    (
      'current incompleto',
      () async => http.Response('{"current":{}}', 200),
      WeatherFailureReason.invalidResponse,
      1,
    ),
    (
      'timeout',
      () async => throw TimeoutException(''),
      WeatherFailureReason.timeout,
      2,
    ),
    (
      'red',
      () async => throw const SocketException(''),
      WeatherFailureReason.network,
      2,
    ),
  ]) {
    test(name, () async {
      await expectLater(
        repo(respond).fetchCurrentWeather(),
        throwsA(
          isA<WeatherException>().having((e) => e.reason, 'motivo', reason),
        ),
      );
      expect(calls, count);
    });
  }
}
