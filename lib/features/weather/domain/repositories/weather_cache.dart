import '../entities/weather.dart';

abstract interface class WeatherCache {
  Future<void> save(Weather weather);
  Future<Weather?> read();
}
