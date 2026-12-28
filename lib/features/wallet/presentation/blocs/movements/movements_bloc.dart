import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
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
    on<MovementsSessionChanged>(_onSessionChanged);
    on<MovementsSummaryArrived>(_onSummaryArrived);
    on<MovementsWatchFailed>(_onWatchFailed);
    on<MovementAdded>(_onAdded);
    on<MovementRemoved>(_onRemoved);
    on<MovementUpdated>(_onUpdated);
    on<MovementsCleared>(_onCleared);
    // Reto 4: actualizar el filtro de presentación.
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>(_onSearchChanged);
  }

  /// Repositorio recibido mediante inyección de dependencias.
  final WalletRepository _repository;
  StreamSubscription<WalletSummary>? _watchSubscription;
  int _sessionGeneration = 0;
  String? _watchedUid;
  WalletSummary? _confirmedSummary;
  final Map<int, Movement> _pendingEdits = {};
  int _nextEditId = 0;
  Future<void> _editQueue = Future<void>.value();
  String _searchQuery = '';

  Future<void> _onSessionChanged(
    MovementsSessionChanged event,
    Emitter<MovementsState> emit,
  ) async {
    if (_watchedUid == event.uid) return;
    _watchedUid = event.uid;
    final generation = ++_sessionGeneration;
    _confirmedSummary = null;
    _pendingEdits.clear();
    _editQueue = Future<void>.value();
    _searchQuery = '';
    await _watchSubscription?.cancel();
    _watchSubscription = null;
    if (emit.isDone || generation != _sessionGeneration) return;
    emit(const MovementsInitial());
    if (event.uid == null) return;
    emit(const MovementsLoading());
    _watchSubscription = _repository.watchSummary().listen(
      (summary) {
        if (!isClosed && generation == _sessionGeneration) {
          add(MovementsSummaryArrived(generation, summary));
        }
      },
      onError: (Object _, StackTrace _) {
        if (!isClosed) add(MovementsWatchFailed(generation));
      },
    );
  }

  void _onSummaryArrived(
    MovementsSummaryArrived event,
    Emitter<MovementsState> emit,
  ) {
    if (event.generation != _sessionGeneration || _watchedUid == null) return;
    // Un eco optimista no confirma la escritura. Conservar los demás
    // cambios del flujo, incluso si una edición está esperando respuesta.
    if (_pendingEdits.isNotEmpty) {
      final confirmed = {
        for (final item in _confirmedSummary!.movements) item.id: item,
      };
      final reconciled = WalletSummary(
        movements: [
          for (final item in event.summary.movements)
            if (_pendingEdits.containsValue(item))
              confirmed[item.id] ?? item
            else
              item,
        ],
      );
      if (reconciled != _confirmedSummary) _confirmedSummary = reconciled;
      return;
    }
    _confirmedSummary = event.summary;
    final filter = switch (state) {
      MovementsReady(:final filter) => filter,
      MovementsFailure(:final filter) => filter,
      _ => MovementFilter.all,
    };
    emit(MovementsReady(event.summary, filter: filter, query: _searchQuery));
  }

  void _onWatchFailed(
    MovementsWatchFailed event,
    Emitter<MovementsState> emit,
  ) {
    if (event.generation != _sessionGeneration || _watchedUid == null) return;
    emit(
      MovementsFailure(
        loadFailureMessage,
        summary: _getPreviousSummary(state),
        query: _searchQuery,
        filter: switch (state) {
          MovementsReady(:final filter) => filter,
          MovementsFailure(:final filter) => filter,
          _ => MovementFilter.all,
        },
      ),
    );
  }

  @override
  Future<void> close() async {
    ++_sessionGeneration;
    await _watchSubscription?.cancel();
    await super.close();
  }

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
  /// Carga o recarga el resumen financiero.
  ///
  /// Conserva el resumen y filtro anteriores antes
  /// de pasar temporalmente a MovementsLoading.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;

    // Guardar el historial antes de emitir Loading.
    final previousSummary = _getPreviousSummary(state);

    // Guardar también el filtro seleccionado.
    final previousFilter = switch (state) {
      MovementsReady(:final filter) => filter,
      MovementsFailure(:final filter) => filter,
      _ => MovementFilter.all,
    };

    emit(const MovementsLoading());

    await _execute(
      emit,
      loadFailureMessage,
      _repository.loadSummary,
      previousSummary: previousSummary,
      previousFilter: previousFilter,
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
  WalletSummary _withPending(WalletSummary confirmed) {
    final movements = List<Movement>.of(confirmed.movements);
    for (final edit in _pendingEdits.values) {
      final index = movements.indexWhere((item) => item.id == edit.id);
      if (index >= 0) movements[index] = edit;
    }
    return WalletSummary(movements: List<Movement>.unmodifiable(movements));
  }

  MovementFilter _currentFilter() => switch (state) {
    MovementsReady(:final filter) => filter,
    MovementsFailure(:final filter) => filter,
    _ => MovementFilter.all,
  };

  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) async {
    final base = _pendingEdits.isEmpty
        ? _getPreviousSummary(state)
        : _confirmedSummary;
    if (base == null || !base.movements.any((m) => m.id == event.movement.id)) {
      return _execute(
        emit,
        updateFailureMessage,
        () => _repository.updateMovement(event.movement),
      );
    }
    _confirmedSummary ??= base;
    final generation = _sessionGeneration;
    final editId = ++_nextEditId;
    _pendingEdits[editId] = event.movement;
    emit(
      MovementsReady(
        _withPending(_confirmedSummary!),
        filter: _currentFilter(),
        query: _searchQuery,
        isSyncing: true,
      ),
    );

    final previous = _editQueue;
    final completion = Completer<void>();
    _editQueue = completion.future;
    try {
      await previous;
      final revision = _confirmedSummary;
      if (generation != _sessionGeneration || emit.isDone) return;
      final updated = await _repository.updateMovement(event.movement);
      if (generation != _sessionGeneration || emit.isDone) return;
      if (identical(revision, _confirmedSummary) ||
          _confirmedSummary == updated) {
        _confirmedSummary = updated;
      }
      _pendingEdits.remove(editId);
      emit(
        MovementsReady(
          _withPending(_confirmedSummary!),
          filter: _currentFilter(),
          query: _searchQuery,
          isSyncing: _pendingEdits.isNotEmpty,
        ),
      );
    } on Exception {
      if (generation != _sessionGeneration || emit.isDone) return;
      _pendingEdits.remove(editId);
      emit(
        MovementsFailure(
          updateFailureMessage,
          summary: _withPending(_confirmedSummary!),
          filter: _currentFilter(),
          query: _searchQuery,
          isSyncing: _pendingEdits.isNotEmpty,
        ),
      );
    } finally {
      if (generation == _sessionGeneration) _pendingEdits.remove(editId);
      completion.complete();
    }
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

  /// Ejecuta una operación del repositorio y conserva
  /// el resumen y filtro previamente seleccionados.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation, {
    WalletSummary? previousSummary,
    MovementFilter? previousFilter,
  }) async {
    if (emit.isDone) return;

    // Conservar el último resumen disponible.
    final availableSummary = previousSummary ?? _getPreviousSummary(state);

    // Recuperar el filtro actual antes de ejecutar la operación.
    final initialFilter =
        previousFilter ??
        switch (state) {
          MovementsReady(:final filter) => filter,
          MovementsFailure(:final filter) => filter,
          _ => MovementFilter.all,
        };

    // Consultar el filtro más reciente al finalizar la operación.
    //
    // Esto también permite conservar un cambio de filtro
    // realizado mientras el repositorio estaba trabajando.
    MovementFilter currentFilter() {
      return switch (state) {
        MovementsReady(:final filter) => filter,
        MovementsFailure(:final filter) => filter,
        _ => initialFilter,
      };
    }

    final generation = _sessionGeneration;
    try {
      final prior = _confirmedSummary;
      final updatedSummary = await operation();

      if (emit.isDone || generation != _sessionGeneration) return;
      if (identical(prior, _confirmedSummary)) {
        _confirmedSummary = updatedSummary;
      }

      // Actualizar los datos sin restablecer el filtro.
      emit(
        MovementsReady(
          _withPending(_confirmedSummary!),
          isSyncing: _pendingEdits.isNotEmpty,
          filter: currentFilter(),
          query: _searchQuery,
        ),
      );
    } on Exception {
      if (emit.isDone || generation != _sessionGeneration) return;

      // Conservar tanto el historial como el filtro
      // si la operación falla.
      emit(
        MovementsFailure(
          failureMessage,
          summary: _confirmedSummary == null
              ? availableSummary
              : _withPending(_confirmedSummary!),
          isSyncing: _pendingEdits.isNotEmpty,
          filter: currentFilter(),
          query: _searchQuery,
        ),
      );
    }
  }

  /// Actualiza el filtro utilizado para mostrar los movimientos.
  ///
  /// No consulta el repositorio ni modifica los datos financieros.
  /// Únicamente emite un nuevo MovementsReady con el filtro solicitado.
  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final currentState = state;

    // Solo se puede cambiar el filtro cuando existe
    // un resumen financiero disponible.
    if (currentState is! MovementsReady) {
      return;
    }

    // Evitar emitir un estado idéntico si el filtro
    // seleccionado ya está activo.
    if (currentState.filter == event.filter) {
      return;
    }

    // Actualizar únicamente el filtro.
    //
    // copyWith conserva:
    // - El resumen financiero completo.
    // - El saldo total.
    // - El indicador isSaving del Reto 2.
    emit(currentState.copyWith(filter: event.filter));
  }

  void _onSearchChanged(
    MovementsSearchChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      if (current.query == event.query) return;
      _searchQuery = event.query;
      emit(current.copyWith(query: event.query));
    } else if (current is MovementsFailure && current.summary != null) {
      _searchQuery = event.query;
      emit(
        MovementsReady(
          current.summary!,
          filter: current.filter,
          query: event.query,
          isSyncing: current.isSyncing,
        ),
      );
    }
  }
}
