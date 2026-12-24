import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/weather.dart';
import '../domain/failures/weather_failure.dart';
import '../domain/repositories/weather_cache.dart';
import 'open_meteo_mapper.dart';

class PreferencesWeatherCache implements WeatherCache {
  PreferencesWeatherCache({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  static const key = 'open_meteo.cusco.current.v1';

  @override
  Future<void> save(Weather weather) {
    // Lista explícita de campos meteorológicos, sin URL ni cabeceras.
    return _preferences.setString(
      key,
      jsonEncode({
        'temperature_2m': weather.temperatureC,
        'wind_speed_10m': weather.windSpeedKmh,
        'weather_code': weather.weatherCode,
        'time': weather.observedAt.toIso8601String(),
      }),
    );
  }

  @override
  Future<Weather?> read() async {
    final raw = await _preferences.getString(key);
    if (raw == null) return null;
    try {
      return OpenMeteoMapper.fromJson({'current': jsonDecode(raw)});
    } on FormatException {
      return null;
    } on WeatherException {
      return null;
    }
  }
}
