abstract final class ApiConfig {
  static const githubToken = String.fromEnvironment('GITHUB_TOKEN');
  static const frankfurterUrl = 'https://api.frankfurter.dev/v2/rate/USD/PEN';
  static const openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );
  static const openMeteoApiKey = String.fromEnvironment('OPEN_METEO_API_KEY');
  static const cuscoLatitude = -13.5319;
  static const cuscoLongitude = -71.9675;
  static const cuscoName = 'Cusco';
}
