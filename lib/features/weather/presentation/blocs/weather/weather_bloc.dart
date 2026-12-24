import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/failures/weather_failure.dart';
import '../../../domain/repositories/weather_repository.dart';
import 'weather_event.dart';
import 'weather_state.dart';

class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc({required WeatherRepository repository})
    : super(const WeatherInitial()) {
    on<WeatherEvent>((event, emit) async {
      if (state is WeatherLoading) return;
      emit(const WeatherLoading());
      try {
        final weather = await repository.fetchCurrentWeather();
        if (!emit.isDone) emit(WeatherReady(weather));
      } on WeatherException catch (error) {
        if (!emit.isDone) emit(WeatherFailure(error.reason));
      } on Exception {
        if (!emit.isDone) {
          emit(const WeatherFailure(WeatherFailureReason.unknown));
        }
      }
    });
  }
}
