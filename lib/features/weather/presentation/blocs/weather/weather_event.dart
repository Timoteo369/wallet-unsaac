sealed class WeatherEvent {
  const WeatherEvent();
}

final class WeatherRequested extends WeatherEvent {
  const WeatherRequested();
}

final class WeatherRetryRequested extends WeatherEvent {
  const WeatherRetryRequested();
}
