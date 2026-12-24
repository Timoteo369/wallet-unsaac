import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/exchange_rate.dart';
import '../../domain/failures/exchange_exception.dart';
import '../../domain/repositories/exchange_repository.dart';

final class ExchangeRequested {
  const ExchangeRequested();
}

sealed class ExchangeState {
  const ExchangeState();
}

final class ExchangeInitial extends ExchangeState {
  const ExchangeInitial();
}

final class ExchangeLoading extends ExchangeState {
  const ExchangeLoading();
}

final class ExchangeReady extends ExchangeState {
  const ExchangeReady(this.value);
  final ExchangeRate value;
}

final class ExchangeFailure extends ExchangeState {
  const ExchangeFailure(this.reason);
  final ExchangeFailureReason reason;
}

class ExchangeBloc extends Bloc<ExchangeRequested, ExchangeState> {
  ExchangeBloc(ExchangeRepository repository) : super(const ExchangeInitial()) {
    on<ExchangeRequested>((event, emit) async {
      if (state is ExchangeLoading) return;
      emit(const ExchangeLoading());
      try {
        final result = await repository.fetchUsdPen();
        if (!emit.isDone) emit(ExchangeReady(result));
      } on ExchangeException catch (e) {
        if (!emit.isDone) emit(ExchangeFailure(e.reason));
      } on Exception {
        if (!emit.isDone) {
          emit(const ExchangeFailure(ExchangeFailureReason.unknown));
        }
      }
    });
  }
}
