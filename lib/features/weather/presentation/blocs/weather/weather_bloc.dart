import '../../../domain/entities/weather.dart';
import '../../../domain/repositories/weather_cache.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/failures/weather_failure.dart';
import '../../../domain/repositories/weather_repository.dart';
import 'weather_event.dart';
import 'weather_state.dart';

class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc({required WeatherRepository repository, WeatherCache? cache})
    : super(const WeatherInitial()) {
    on<WeatherEvent>((event, emit) async {
      if (state is WeatherLoading) return;
      emit(const WeatherLoading());
      try {
        final weather = await repository.fetchCurrentWeather();
        if (emit.isDone) return;
        _lastValid = weather;
        try {
          await cache?.save(weather);
        } on Exception {
          // Un fallo de almacenamiento no invalida la respuesta recibida.
        }
        if (!emit.isDone) emit(WeatherReady(weather));
      } on WeatherException catch (error) {
        if (emit.isDone) return;
        if (const {
          WeatherFailureReason.network,
          WeatherFailureReason.timeout,
          WeatherFailureReason.server,
        }.contains(error.reason)) {
          try {
            _lastValid ??= await cache?.read();
          } on Exception {
            // Sin dato local disponible se conserva el error original de red.
          }
          if (emit.isDone) return;
          final previous = _lastValid;
          if (previous != null) {
            emit(WeatherStale(previous, error.reason));
            return;
          }
        }
        emit(WeatherFailure(error.reason));
      } on Exception {
        if (!emit.isDone) {
          emit(const WeatherFailure(WeatherFailureReason.unknown));
        }
      }
    });
  }

  Weather? _lastValid;
}
