import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../../../core/config/api_config.dart';
import '../../domain/entities/weather.dart';
import '../../domain/failures/weather_failure.dart';
import '../../domain/repositories/weather_repository.dart';
import '../open_meteo_mapper.dart';

class OpenMeteoWeatherRepository implements WeatherRepository {
  OpenMeteoWeatherRepository({
    required this.client,
    this.timeout = const Duration(seconds: 8),
    this.retryDelay = const Duration(milliseconds: 400),
  });
  final http.Client client;
  final Duration timeout;
  final Duration retryDelay;

  Uri get _endpoint => Uri.parse(ApiConfig.openMeteoBaseUrl).replace(
    path: '/v1/forecast',
    queryParameters: {
      'latitude': ApiConfig.cuscoLatitude.toString(),
      'longitude': ApiConfig.cuscoLongitude.toString(),
      'current': 'temperature_2m,wind_speed_10m,weather_code',
      'timezone': 'America/Lima',
    },
  );

  @override
  Future<Weather> fetchCurrentWeather() async {
    try {
      return await _fetch();
    } on WeatherException catch (error) {
      if (!const {
        WeatherFailureReason.network,
        WeatherFailureReason.timeout,
        WeatherFailureReason.server,
      }.contains(error.reason)) {
        rethrow;
      }
      await Future<void>.delayed(retryDelay);
      return _fetch();
    }
  }

  Future<Weather> _fetch() async {
    try {
      final response = await client
          .get(
            _endpoint,
            headers: {
              'Accept': 'application/json',
              if (ApiConfig.openMeteoApiKey.isNotEmpty)
                'Authorization': 'Bearer ${ApiConfig.openMeteoApiKey}',
            },
          )
          .timeout(timeout);
      final status = response.statusCode;
      if (status < 200 || status >= 300) {
        throw WeatherException(switch (status) {
          401 => WeatherFailureReason.unauthorized,
          404 => WeatherFailureReason.notFound,
          >= 500 && < 600 => WeatherFailureReason.server,
          _ => WeatherFailureReason.unknown,
        });
      }
      return OpenMeteoMapper.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)),
      );
    } on TimeoutException {
      throw const WeatherException(WeatherFailureReason.timeout);
    } on SocketException {
      throw const WeatherException(WeatherFailureReason.network);
    } on http.ClientException {
      throw const WeatherException(WeatherFailureReason.network);
    } on FormatException {
      throw const WeatherException(WeatherFailureReason.invalidResponse);
    } on WeatherException {
      rethrow;
    } on Exception {
      throw const WeatherException(WeatherFailureReason.unknown);
    }
  }
}
