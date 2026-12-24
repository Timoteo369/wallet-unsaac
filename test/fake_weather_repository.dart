import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

class FakeWeatherRepository implements WeatherRepository {
  bool offline = false;
  int calls = 0;
  @override
  Future<Weather> fetchCurrentWeather() async {
    calls++;
    if (offline) throw const WeatherException(WeatherFailureReason.network);
    return Weather(
      city: 'Cusco',
      temperatureC: 17,
      windSpeedKmh: 4,
      weatherCode: 0,
      condition: 'Despejado',
      observedAt: DateTime(2026),
    );
  }
}
