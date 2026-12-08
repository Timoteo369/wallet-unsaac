import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Repositorio simulado para probar MovementsBloc.
///
/// Permite controlar los datos y provocar errores de manera
/// independiente de la implementación real.
class _FakeWalletRepository implements WalletRepository {
  _FakeWalletRepository({
    List<Movement>? initialMovements,
    this.failToLoad = false,
    this.failToAdd = false,
    this.failToRemove = false,
    this.failToClear = false,
  }) : _movements = List<Movement>.of(initialMovements ?? []);

  final List<Movement> _movements;

  bool failToLoad;
  final bool failToAdd;
  final bool failToRemove;
  final bool failToClear;

  /// Devuelve una copia inmutable del estado actual.
  WalletSummary get _summary =>
      WalletSummary(movements: List.unmodifiable(_movements));

  @override
  Future<WalletSummary> loadSummary() async {
    if (failToLoad) {
      throw Exception('Error simulado de carga');
    }

    return _summary;
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    // Simular un error al registrar un movimiento.
    if (failToAdd) {
      throw Exception('Error simulado al agregar');
    }

    _movements.add(movement);
    return _summary;
  }

  @override
  Future<WalletSummary> softDelete(String movementId) =>
      removeMovement(movementId);

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    // Simular un error al eliminar un movimiento.
    if (failToRemove) {
      throw Exception('Error simulado al eliminar');
    }

    _movements.removeWhere((movement) => movement.id == movementId);

    return _summary;
  }

  /// Actualiza un movimiento conservando su posición.
  ///
  /// Permite verificar las operaciones de edición del BLoC.
  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    // Localizar el movimiento por su identificador.
    final index = _movements.indexWhere((item) => item.id == movement.id);

    // Simular un error cuando no existe el movimiento.
    if (index == -1) {
      throw Exception('No existe el movimiento con ID ${movement.id}');
    }

    // Reemplazar el movimiento en su posición original.
    _movements[index] = movement;

    // Devolver el resumen actualizado.
    return _summary;
  }

  @override
  Future<WalletSummary> clearMovements() async {
    // Simular un error al vaciar el historial.
    if (failToClear) {
      throw Exception('Error simulado al vaciar');
    }

    _movements.clear();
    return _summary;
  }

  @override
  Stream<WalletSummary> watchSummary() async* {
    yield await loadSummary();
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();
}

void main() {
  // Datos controlados para las pruebas.
  final ingreso = Movement(
    id: 'mov_001',
    title: 'Ingreso de prueba',
    category: 'Trabajo',
    amount: 100.00,
    type: MovementType.income,
    date: DateTime(2026, 11, 2),
  );

  final egreso = Movement(
    id: 'mov_002',
    title: 'Egreso de prueba',
    category: 'Alimentación',
    amount: 25.50,
    type: MovementType.expense,
    date: DateTime(2026, 11, 3),
  );

  group('MovementsBloc - operaciones principales', () {
    // PRUEBA 1: CARGAR MOVIMIENTOS.
    blocTest<MovementsBloc, MovementsState>(
      'Emite Loading y Ready al iniciar correctamente',
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(initialMovements: [ingreso]),
      ),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: [ingreso])),
      ],
    );

    // PRUEBA 2: AGREGAR MOVIMIENTO.
    blocTest<MovementsBloc, MovementsState>(
      'Agrega un egreso y actualiza el resumen',
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(initialMovements: [ingreso]),
      ),
      act: (bloc) => bloc.add(MovementAdded(egreso)),
      expect: () => [
        MovementsReady(WalletSummary(movements: [ingreso, egreso])),
      ],
    );

    // PRUEBA 3: ELIMINAR MOVIMIENTO.
    blocTest<MovementsBloc, MovementsState>(
      'Elimina un movimiento por su identificador',
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(initialMovements: [ingreso, egreso]),
      ),
      act: (bloc) => bloc.add(const MovementRemoved('mov_001')),
      expect: () => [
        MovementsReady(WalletSummary(movements: [egreso])),
      ],
    );

    // PRUEBA 4: VACIAR HISTORIAL.
    blocTest<MovementsBloc, MovementsState>(
      'Vacía el historial de movimientos',
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(initialMovements: [ingreso, egreso]),
      ),
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [MovementsReady(WalletSummary(movements: []))],
    );

    // PRUEBA 5: ERROR DE CARGA.
    blocTest<MovementsBloc, MovementsState>(
      'Emite Failure cuando falla la carga del repositorio',
      build: () =>
          MovementsBloc(repository: _FakeWalletRepository(failToLoad: true)),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );

    // PRUEBA 6: ERROR AL AGREGAR UN MOVIMIENTO.
    blocTest<MovementsBloc, MovementsState>(
      'Emite Failure cuando falla el registro de un movimiento',
      build: () =>
          MovementsBloc(repository: _FakeWalletRepository(failToAdd: true)),
      act: (bloc) => bloc.add(MovementAdded(ingreso)),
      expect: () => [const MovementsFailure(MovementsBloc.addFailureMessage)],
    );

    // PRUEBA 7: ERROR AL ELIMINAR UN MOVIMIENTO.
    blocTest<MovementsBloc, MovementsState>(
      'Emite Failure cuando falla la eliminación',
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(
          initialMovements: [ingreso],
          failToRemove: true,
        ),
      ),
      act: (bloc) => bloc.add(const MovementRemoved('mov_001')),
      expect: () => [
        const MovementsFailure(MovementsBloc.removeFailureMessage),
      ],
    );

    // PRUEBA 8: ERROR AL VACIAR EL HISTORIAL.
    blocTest<MovementsBloc, MovementsState>(
      'Emite Failure cuando falla el vaciado del historial',
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(
          initialMovements: [ingreso, egreso],
          failToClear: true,
        ),
      ),
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [const MovementsFailure(MovementsBloc.clearFailureMessage)],
    );

    // PRUEBA 9: RECUPERACIÓN DESPUÉS DE UN ERROR DE CARGA.
    final retryRepository = _FakeWalletRepository(
      initialMovements: [ingreso],
      failToLoad: true,
    );

    blocTest<MovementsBloc, MovementsState>(
      'Permite reintentar la carga después de un error',

      build: () => MovementsBloc(repository: retryRepository),

      act: (bloc) async {
        // Escuchar el error antes de enviar el primer evento.
        final failure = bloc.stream.firstWhere(
          (state) => state is MovementsFailure,
        );

        // Primer intento: el repositorio falla.
        bloc.add(const MovementsStarted());
        await failure;

        // Simular la recuperación del repositorio.
        retryRepository.failToLoad = false;

        // Escuchar el resultado del segundo intento.
        final ready = bloc.stream.firstWhere(
          (state) => state is MovementsReady,
        );

        // Segundo intento: la carga debe funcionar.
        bloc.add(const MovementsStarted());
        await ready;
      },

      expect: () => [
        // Primer intento.
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),

        // Segundo intento.
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: [ingreso])),
      ],
    );

    // PRUEBA 10: ACTUALIZAR UN MOVIMIENTO EXISTENTE.
    final egresoCorregido = egreso.copyWith(
      title: 'Egreso corregido',
      amount: 15.50,
    );

    blocTest<MovementsBloc, MovementsState>(
      'Actualiza un movimiento sin cambiar ID, posición ni cantidad',

      build: () => MovementsBloc(
        repository: _FakeWalletRepository(initialMovements: [ingreso, egreso]),
      ),

      // Solicitar la actualización del segundo movimiento.
      act: (bloc) => bloc.add(MovementUpdated(egresoCorregido)),

      // Comprobar que el BLoC emite el resumen actualizado.
      expect: () => [
        MovementsReady(WalletSummary(movements: [ingreso, egresoCorregido])),
      ],

      // Verificar los criterios de aceptación del reto.
      verify: (bloc) {
        final state = bloc.state;
        expect(state, isA<MovementsReady>());

        final summary = (state as MovementsReady).summary;

        // No se crean movimientos duplicados.
        expect(summary.movements.length, 2);

        // El primer movimiento conserva su posición.
        expect(summary.movements[0], ingreso);

        // El movimiento editado conserva su ID y posición.
        expect(summary.movements[1].id, egreso.id);
        expect(summary.movements[1].title, 'Egreso corregido');
        expect(summary.movements[1].amount, 15.50);

        // Saldo original: 100.00 - 25.50 = 74.50
        // Saldo actualizado: 100.00 - 15.50 = 84.50
        expect(summary.balance, 84.50);
      },
    );

    // PRUEBA 11: SECUENCIA DE GUARDADO VISIBLE.
    blocTest<MovementsBloc, MovementsState>(
      'Muestra isSaving true y luego false sin ocultar el resumen',

      // Preparar el repositorio con dos movimientos existentes.
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(initialMovements: [ingreso, egreso]),
      ),

      // Simular que la pantalla ya muestra el resumen financiero.
      seed: () => MovementsReady(WalletSummary(movements: [ingreso, egreso])),

      // Registrar un nuevo movimiento.
      act: (bloc) {
        final nuevoMovimiento = Movement(
          id: 'mov_guardado_001',
          title: 'Ingreso adicional',
          category: 'Trabajo',
          amount: 30.00,
          type: MovementType.income,
          date: DateTime(2026, 12, 5),
        );

        bloc.add(MovementAdded(nuevoMovimiento));
      },

      // Comprobar la secuencia exacta de estados.
      expect: () => [
        // Primero: se mantiene la lista original
        // mientras el guardado está en proceso.
        MovementsReady(
          WalletSummary(movements: [ingreso, egreso]),
          isSaving: true,
        ),

        // Después: aparece el movimiento registrado
        // y desaparece el indicador de guardado.
        MovementsReady(
          WalletSummary(
            movements: [
              ingreso,
              egreso,
              Movement(
                id: 'mov_guardado_001',
                title: 'Ingreso adicional',
                category: 'Trabajo',
                amount: 30.00,
                type: MovementType.income,
                date: DateTime(2026, 12, 5),
              ),
            ],
          ),
          isSaving: false,
        ),
      ],

      // Verificar el estado final.
      verify: (bloc) {
        final state = bloc.state;

        expect(state, isA<MovementsReady>());

        final ready = state as MovementsReady;

        expect(ready.isSaving, isFalse);
        expect(ready.summary.movements.length, 3);
        expect(ready.summary.movements.last.amount, 30.00);
      },
    );

    // PRUEBA 12: ERROR DURANTE EL GUARDADO.
    blocTest<MovementsBloc, MovementsState>(
      'Activa isSaving y emite Failure cuando falla el registro',

      // Simular un repositorio que falla al agregar movimientos.
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(
          initialMovements: [ingreso, egreso],
          failToAdd: true,
        ),
      ),

      // La pantalla ya tiene un resumen disponible.
      seed: () => MovementsReady(WalletSummary(movements: [ingreso, egreso])),

      // Intentar registrar un nuevo ingreso.
      act: (bloc) {
        final nuevo = Movement(
          id: 'mov_error_001',
          title: 'Ingreso fallido',
          category: 'Trabajo',
          amount: 30.00,
          type: MovementType.income,
          date: DateTime(2026, 12, 5),
        );

        bloc.add(MovementAdded(nuevo));
      },

      // Primero se activa el guardado.
      // Luego se comunica el error del repositorio.
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [ingreso, egreso]),
          isSaving: true,
        ),

        MovementsFailure(
          MovementsBloc.addFailureMessage,
          summary: WalletSummary(movements: [ingreso, egreso]),
        ),
      ],

      // Verificar el estado final.
      verify: (bloc) {
        expect(bloc.state, isA<MovementsFailure>());

        final failure = bloc.state as MovementsFailure;

        expect(failure.message, MovementsBloc.addFailureMessage);
      },
    );

    // PRUEBA 13: CONSERVAR EL HISTORIAL SI FALLA UN REGISTRO.
    blocTest<MovementsBloc, MovementsState>(
      'Conserva el resumen anterior cuando falla un registro',

      build: () => MovementsBloc(
        repository: _FakeWalletRepository(
          initialMovements: [ingreso, egreso],
          failToAdd: true,
        ),
      ),

      // Simular una pantalla que ya tiene movimientos.
      seed: () => MovementsReady(WalletSummary(movements: [ingreso, egreso])),

      // Solicitar el registro de otro movimiento.
      act: (bloc) {
        final nuevo = Movement(
          id: 'mov_error_002',
          title: 'Ingreso no registrado',
          category: 'Trabajo',
          amount: 50.00,
          type: MovementType.income,
          date: DateTime(2026, 12, 5),
        );

        bloc.add(MovementAdded(nuevo));
      },

      expect: () => [
        // La lista permanece disponible durante el guardado.
        MovementsReady(
          WalletSummary(movements: [ingreso, egreso]),
          isSaving: true,
        ),

        // El error conserva el resumen anterior.
        MovementsFailure(
          MovementsBloc.addFailureMessage,
          summary: WalletSummary(movements: [ingreso, egreso]),
        ),
      ],

      verify: (bloc) {
        final failure = bloc.state as MovementsFailure;

        expect(failure.hasPreviousSummary, isTrue);
        expect(failure.summary, isNotNull);

        // Los movimientos originales siguen disponibles.
        expect(failure.summary!.movements.length, 2);
        expect(failure.summary!.movements[0], ingreso);
        expect(failure.summary!.movements[1], egreso);

        // No aparece el movimiento cuyo registro falló.
        expect(
          failure.summary!.movements.any(
            (movement) => movement.id == 'mov_error_002',
          ),
          isFalse,
        );
      },
    );

    // PRUEBA 14: CONSERVAR EL HISTORIAL SI FALLA UNA ELIMINACIÓN.
    blocTest<MovementsBloc, MovementsState>(
      'Conserva los movimientos cuando falla una eliminación',

      build: () => MovementsBloc(
        repository: _FakeWalletRepository(
          initialMovements: [ingreso, egreso],
          failToRemove: true,
        ),
      ),

      seed: () => MovementsReady(WalletSummary(movements: [ingreso, egreso])),

      // Intentar eliminar el egreso.
      act: (bloc) => bloc.add(MovementRemoved(egreso.id)),

      expect: () => [
        MovementsFailure(
          MovementsBloc.removeFailureMessage,
          summary: WalletSummary(movements: [ingreso, egreso]),
        ),
      ],

      verify: (bloc) {
        final failure = bloc.state as MovementsFailure;

        expect(failure.hasPreviousSummary, isTrue);
        expect(failure.summary, isNotNull);

        // La eliminación falló: ambos movimientos permanecen.
        expect(failure.summary!.movements.length, 2);
        expect(failure.summary!.movements[0], ingreso);
        expect(failure.summary!.movements[1], egreso);
      },
    );

    // PRUEBA 15: CONSERVAR EL RESUMEN SI FALLA UNA RECARGA.
    blocTest<MovementsBloc, MovementsState>(
      'Conserva el historial anterior cuando falla una recarga',

      // Simular un repositorio cuya consulta falla.
      build: () => MovementsBloc(
        repository: _FakeWalletRepository(
          initialMovements: [ingreso, egreso],
          failToLoad: true,
        ),
      ),

      // Simular que la aplicación ya mostraba movimientos.
      seed: () => MovementsReady(WalletSummary(movements: [ingreso, egreso])),

      // Solicitar una nueva carga.
      act: (bloc) => bloc.add(const MovementsStarted()),

      // Verificar la secuencia exacta.
      expect: () => [
        // Primero se informa que comenzó la recarga.
        const MovementsLoading(),

        // La consulta falla, pero conserva el resumen previo.
        MovementsFailure(
          MovementsBloc.loadFailureMessage,
          summary: WalletSummary(movements: [ingreso, egreso]),
        ),
      ],

      // Comprobar que los datos anteriores siguen disponibles.
      verify: (bloc) {
        expect(bloc.state, isA<MovementsFailure>());

        final failure = bloc.state as MovementsFailure;

        expect(failure.hasPreviousSummary, isTrue);
        expect(failure.summary, isNotNull);

        // Los dos movimientos siguen disponibles.
        expect(failure.summary!.movements.length, 2);
        expect(failure.summary!.movements[0], ingreso);
        expect(failure.summary!.movements[1], egreso);

        // El saldo debe conservar su valor original.
        final expectedSummary = WalletSummary(movements: [ingreso, egreso]);

        expect(failure.summary!.balance, expectedSummary.balance);
      },
    );
  });
}
