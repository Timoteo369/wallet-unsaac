import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que administra los movimientos de Wallet UNSAAC.
///
/// Recibe eventos, consulta el repositorio y emite estados.
/// No depende de widgets, BuildContext ni Firebase.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  // Conservamos el parámetro público y el atributo privado.
  /// Constructor público utilizado por la aplicación y las pruebas.
  MovementsBloc({required WalletRepository repository})
    : this._internal(repository);

  /// Constructor interno que inicializa la dependencia.
  MovementsBloc._internal(this._repository) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementRemoved>(_onRemoved);
    on<MovementUpdated>(_onUpdated);
    on<MovementsCleared>(_onCleared);
  }

  /// Repositorio recibido mediante inyección de dependencias.
  final WalletRepository _repository;

  /// Mensajes estables para mostrar errores al usuario.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';

  static const String addFailureMessage = 'No se pudo registrar el movimiento.';

  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';

  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  /// Mensaje mostrado cuando falla la edición de un movimiento.
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';

  /// Procesa la carga inicial de los movimientos.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;

    emit(const MovementsLoading());

    await _execute(emit, loadFailureMessage, _repository.loadSummary);
  }

  /// Procesa el registro de un movimiento financiero.
  ///
  /// Cuando existe un resumen disponible, activa el indicador
  /// de guardado sin ocultar los movimientos actuales.
  Future<void> _onAdded(MovementAdded event, Emitter<MovementsState> emit) {
    final currentState = state;

    // Mostrar el estado de guardado únicamente si
    // ya existe un resumen financiero disponible.
    if (currentState is MovementsReady && !currentState.isSaving) {
      emit(currentState.copyWith(isSaving: true));
    }

    // Registrar el movimiento mediante el repositorio.
    //
    // _execute emite MovementsReady con el resumen actualizado
    // e isSaving: false cuando la operación termina correctamente.
    //
    // Si ocurre una excepción, emite MovementsFailure.
    return _execute(
      emit,
      addFailureMessage,
      () => _repository.addMovement(event.movement),
    );
  }

  /// Procesa la eliminación de un movimiento.
  Future<void> _onRemoved(MovementRemoved event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      removeFailureMessage,
      () => _repository.removeMovement(event.movementId),
    );
  }

  /// Procesa la solicitud de edición de un movimiento.
  ///
  /// Envía el movimiento actualizado al repositorio.
  /// Si la operación funciona, emite MovementsReady
  /// con el nuevo resumen financiero.
  Future<void> _onUpdated(MovementUpdated event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      updateFailureMessage,
      () => _repository.updateMovement(event.movement),
    );
  }

  /// Procesa la limpieza de todos los movimientos.
  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(emit, clearFailureMessage, _repository.clearMovements);
  }

  /// Ejecuta una operación y emite el estado correspondiente.
  ///
  /// Centraliza el manejo de resultados y excepciones.
  /// emit.isDone evita emitir después de finalizar el manejador.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation,
  ) async {
    if (emit.isDone) return;

    try {
      final summary = await operation();

      if (emit.isDone) return;

      emit(MovementsReady(summary));
    } on Exception {
      if (emit.isDone) return;

      emit(MovementsFailure(failureMessage));
    }
  }
}
