import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// BLoC que administra los movimientos de Wallet UNSAAC.
///
/// Recibe eventos, ejecuta operaciones mediante el repositorio
/// y emite estados que representan el resultado de cada operación.
///
/// No depende de widgets, BuildContext ni Firebase.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  /// Constructor público utilizado por la aplicación y las pruebas.
  MovementsBloc({required WalletRepository repository})
    : this._internal(repository);

  /// Inicializa el BLoC y registra los manejadores de eventos.
  MovementsBloc._internal(this._repository) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementRemoved>(_onRemoved);
    on<MovementUpdated>(_onUpdated);
    on<MovementsCleared>(_onCleared);
  }

  /// Repositorio recibido mediante inyección de dependencias.
  final WalletRepository _repository;

  // ============================================================
  // MENSAJES DE ERROR
  // ============================================================

  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';

  static const String addFailureMessage = 'No se pudo registrar el movimiento.';

  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';

  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';

  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  // ============================================================
  // RECUPERACIÓN DEL RESUMEN ANTERIOR
  // ============================================================

  /// Obtiene el último resumen disponible dentro de un estado.
  ///
  /// - Ready: contiene el resumen financiero actual.
  /// - Failure: puede conservar el resumen anterior.
  /// - Initial o Loading: no contienen un resumen.
  ///
  /// Esta función evita duplicar la lógica de recuperación.
  WalletSummary? _getPreviousSummary(MovementsState currentState) {
    return switch (currentState) {
      MovementsReady(:final summary) => summary,
      MovementsFailure(:final summary) => summary,
      _ => null,
    };
  }

  // ============================================================
  // CARGA DE MOVIMIENTOS
  // ============================================================

  /// Carga o vuelve a cargar los movimientos financieros.
  ///
  /// Conserva el último resumen ANTES de emitir Loading.
  /// Así, si la consulta falla, se pueden recuperar los datos
  /// que estaban disponibles previamente.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;

    // Recuperar los datos anteriores antes de cambiar el estado.
    final previousSummary = _getPreviousSummary(state);

    // Informar que comenzó la carga.
    emit(const MovementsLoading());

    // Ejecutar la consulta conservando el resumen anterior.
    await _execute(
      emit,
      loadFailureMessage,
      _repository.loadSummary,
      previousSummary: previousSummary,
    );
  }

  // ============================================================
  // REGISTRO DE MOVIMIENTOS
  // ============================================================

  /// Registra un nuevo movimiento financiero.
  ///
  /// Si ya existe un resumen disponible, activa el indicador
  /// de guardado sin ocultar el saldo ni el historial.
  Future<void> _onAdded(MovementAdded event, Emitter<MovementsState> emit) {
    final currentState = state;

    // Evitar emitir nuevamente el mismo estado de guardado.
    if (currentState is MovementsReady && !currentState.isSaving) {
      emit(currentState.copyWith(isSaving: true));
    }

    // Delegar el registro al repositorio.
    //
    // Si termina correctamente, _execute emite Ready con
    // isSaving: false y el resumen actualizado.
    //
    // Si falla, conserva el resumen previo.
    return _execute(
      emit,
      addFailureMessage,
      () => _repository.addMovement(event.movement),
    );
  }

  // ============================================================
  // ELIMINACIÓN DE MOVIMIENTOS
  // ============================================================

  /// Elimina un movimiento utilizando su identificador.
  ///
  /// Si la operación falla, el resumen anterior se conserva.
  Future<void> _onRemoved(MovementRemoved event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      removeFailureMessage,
      () => _repository.removeMovement(event.movementId),
    );
  }

  // ============================================================
  // EDICIÓN DE MOVIMIENTOS
  // ============================================================

  /// Actualiza un movimiento financiero existente.
  ///
  /// El repositorio lo reemplaza por su identificador sin
  /// modificar su posición en el historial.
  Future<void> _onUpdated(MovementUpdated event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      updateFailureMessage,
      () => _repository.updateMovement(event.movement),
    );
  }

  // ============================================================
  // VACIADO DEL HISTORIAL
  // ============================================================

  /// Elimina todos los movimientos financieros.
  ///
  /// Si ocurre un error, conserva el resumen anterior.
  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(emit, clearFailureMessage, _repository.clearMovements);
  }

  // ============================================================
  // EJECUCIÓN CENTRALIZADA DE OPERACIONES
  // ============================================================

  /// Ejecuta una operación financiera y administra sus estados.
  ///
  /// En caso de éxito:
  ///   Emite MovementsReady con el resumen actualizado.
  ///
  /// En caso de error:
  ///   Emite MovementsFailure con el mensaje correspondiente
  ///   y conserva el último resumen disponible.
  ///
  /// previousSummary permite conservar los datos cuando
  /// el estado cambia previamente a MovementsLoading.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    WalletSummary? previousSummary,
  }) async {
    if (emit.isDone) return;

    // Utilizar el resumen recibido o recuperarlo del estado actual.
    final availableSummary = previousSummary ?? _getPreviousSummary(state);

    try {
      // Ejecutar la operación solicitada al repositorio.
      final updatedSummary = await operation();

      // Evitar emisiones posteriores al cierre del manejador.
      if (emit.isDone) return;

      // Operación exitosa.
      //
      // isSaving vuelve a false por su valor predeterminado.
      emit(MovementsReady(updatedSummary));
    } on Exception {
      if (emit.isDone) return;

      // Comunicar el error sin descartar los datos disponibles.
      emit(MovementsFailure(failureMessage, summary: availableSummary));
    }
  }
}
