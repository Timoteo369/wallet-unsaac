import 'fake_weather_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

void main() {
  for (final offline in [true, false]) {
    test('Consulta con offline=$offline', () async {
      final bloc = WeatherBloc(
        repository: FakeWeatherRepository()..offline = offline,
      );
      addTearDown(bloc.close);
      expect(bloc.state, isA<WeatherInitial>());
      final check = expectLater(
        bloc.stream,
        emitsInOrder([
          isA<WeatherLoading>(),
          offline
              ? isA<WeatherFailure>().having(
                  (e) => e.reason,
                  'motivo',
                  WeatherFailureReason.network,
                )
              : isA<WeatherReady>(),
        ]),
      );
      bloc.add(const WeatherRequested());
      await check;
    });
  }
}
