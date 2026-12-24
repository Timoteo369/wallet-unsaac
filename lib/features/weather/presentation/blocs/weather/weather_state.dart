import '../../../domain/entities/weather.dart';
import '../../../domain/failures/weather_failure.dart';

sealed class WeatherState {
  const WeatherState();
}

final class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

final class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

final class WeatherReady extends WeatherState {
  const WeatherReady(this.weather);
  final Weather weather;
}

final class WeatherFailure extends WeatherState {
  const WeatherFailure(this.reason);
  final WeatherFailureReason reason;
  String get message => reason.message;
}

final class WeatherStale extends WeatherState {
  const WeatherStale(this.weather, this.reason);
  final Weather weather;
  final WeatherFailureReason reason;
}
