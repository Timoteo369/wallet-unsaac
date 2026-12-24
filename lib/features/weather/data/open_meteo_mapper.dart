import '../../../core/config/api_config.dart';
import '../domain/entities/weather.dart';
import '../domain/failures/weather_failure.dart';

abstract final class OpenMeteoMapper {
  static Weather fromJson(Object? json) {
    if (json case {
      'current': {
        'temperature_2m': num temp,
        'wind_speed_10m': num wind,
        'weather_code': int code,
        'time': String time,
      },
    }) {
      final date = DateTime.tryParse(time);
      if (date != null &&
          date.toIso8601String().startsWith(time) &&
          time.length >= 16 &&
          temp.isFinite &&
          wind.isFinite &&
          wind >= 0) {
        return Weather(
          city: ApiConfig.cuscoName,
          temperatureC: temp.toDouble(),
          windSpeedKmh: wind.toDouble(),
          weatherCode: code,
          condition: describeWeatherCode(code),
          observedAt: date,
        );
      }
    }
    throw const WeatherException(WeatherFailureReason.invalidResponse);
  }

  static String describeWeatherCode(int code) => switch (code) {
    0 => 'Despejado',
    1 || 2 => 'Parcialmente nublado',
    3 => 'Nublado',
    45 || 48 => 'Niebla',
    >= 51 && <= 57 => 'Llovizna',
    >= 61 && <= 67 => 'Lluvia',
    >= 71 && <= 77 || 85 || 86 => 'Nieve',
    >= 80 && <= 82 => 'Chubascos',
    95 || 96 || 99 => 'Tormenta',
    _ => 'Variable',
  };
}
