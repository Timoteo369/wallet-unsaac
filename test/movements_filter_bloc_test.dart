import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Repositorio simulado utilizado exclusivamente para las pruebas.
///
/// Permite controlar errores de registro y carga sin utilizar
/// Firebase ni realizar conexiones de red.
class _FilterTestRepository implements WalletRepository {
  _FilterTestRepository({
    required List<Movement> initialMovements,
    this.failToAdd = false,
    this.failToLoad = false,
  }) : _movements = List<Movement>.of(initialMovements);

  final List<Movement> _movements;

  final bool failToAdd;
  final bool failToLoad;

  int loadCount = 0;
  int addCount = 0;

  WalletSummary get _summary =>
      WalletSummary(movements: List<Movement>.unmodifiable(_movements));

  @override
  Future<WalletSummary> loadSummary() async {
    loadCount++;

    if (failToLoad) {
      throw Exception('Error simulado de carga');
    }

    return _summary;
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    addCount++;

    if (failToAdd) {
      throw Exception('Error simulado de registro');
    }

    _movements.add(movement);
    return _summary;
  }

  @override
  Future<WalletSummary> softDelete(String movementId) =>
      removeMovement(movementId);

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    throw UnsupportedError('No utilizado en estas pruebas');
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    throw UnsupportedError('No utilizado en estas pruebas');
  }

  @override
  Future<WalletSummary> clearMovements() async {
    throw UnsupportedError('No utilizado en estas pruebas');
  }

  @override
  Stream<WalletSummary> watchSummary() async* {
    yield await loadSummary();
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();
}

void main() {
  // =====================================================
  // DATOS COMPARTIDOS POR LAS PRUEBAS
  // =====================================================

  final ingreso = Movement(
    id: 'ingreso_01',
    title: 'Sueldo',
    category: 'Trabajo',
    amount: 100.00,
    type: MovementType.income,
    date: DateTime(2026, 12, 5),
  );

  final egreso = Movement(
    id: 'egreso_01',
    title: 'Transporte',
    category: 'Pasajes',
    amount: 40.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  final nuevoEgreso = Movement(
    id: 'egreso_02',
    title: 'Alimentación',
    category: 'Comida',
    amount: 10.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  final initialSummary = WalletSummary(movements: [ingreso, egreso]);

  group('Reto 4 - MovementsBloc y filtros', () {
    // =====================================================
    // PRUEBA 1: CAMBIAR FILTRO SIN CONSULTAR REPOSITORIO
    // =====================================================

    final repository1 = _FilterTestRepository(
      initialMovements: [ingreso, egreso],
    );

    blocTest<MovementsBloc, MovementsState>(
      'Cambia el filtro sin consultar el repositorio',
      build: () => MovementsBloc(repository: repository1),

      // Comenzar con un guardado activo para comprobar
      // que el cambio de filtro respeta isSaving.
      seed: () => MovementsReady(initialSummary, isSaving: true),

      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.expense)),

      expect: () => [
        MovementsReady(
          initialSummary,
          isSaving: true,
          filter: MovementFilter.expense,
        ),
      ],

      verify: (bloc) {
        expect(repository1.loadCount, 0);
        expect(repository1.addCount, 0);

        final ready = bloc.state as MovementsReady;

        expect(ready.isSaving, isTrue);
        expect(ready.filter, MovementFilter.expense);
        expect(ready.visibleMovements, [egreso]);
        expect(ready.summary.balance, 60.00);
      },
    );

    // =====================================================
    // PRUEBA 2: EVITAR ESTADOS DUPLICADOS
    // =====================================================

    final repository2 = _FilterTestRepository(
      initialMovements: [ingreso, egreso],
    );

    blocTest<MovementsBloc, MovementsState>(
      'No emite otro estado si el filtro no cambia',
      build: () => MovementsBloc(repository: repository2),

      seed: () => MovementsReady(initialSummary, filter: MovementFilter.income),

      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),

      // No debe producir nuevas emisiones.
      expect: () => <MovementsState>[],

      verify: (bloc) {
        final ready = bloc.state as MovementsReady;

        expect(ready.filter, MovementFilter.income);
        expect(repository2.loadCount, 0);
        expect(repository2.addCount, 0);
      },
    );

    // =====================================================
    // PRUEBA 3: CONSERVAR FILTRO DESPUÉS DE GUARDAR
    // =====================================================

    final repository3 = _FilterTestRepository(
      initialMovements: [ingreso, egreso],
    );

    blocTest<MovementsBloc, MovementsState>(
      'Conserva el filtro al registrar un movimiento',
      build: () => MovementsBloc(repository: repository3),

      seed: () => MovementsReady(initialSummary, filter: MovementFilter.income),

      // Registrar un egreso mientras el filtro es Ingresos.
      act: (bloc) => bloc.add(MovementAdded(nuevoEgreso)),

      expect: () => [
        // El indicador de guardado se activa sin perder
        // el filtro seleccionado.
        MovementsReady(
          initialSummary,
          isSaving: true,
          filter: MovementFilter.income,
        ),

        // El registro termina y el filtro sigue activo.
        MovementsReady(
          WalletSummary(movements: [ingreso, egreso, nuevoEgreso]),
          filter: MovementFilter.income,
        ),
      ],

      verify: (bloc) {
        final ready = bloc.state as MovementsReady;

        expect(repository3.addCount, 1);
        expect(ready.isSaving, isFalse);

        // El filtro sigue mostrando únicamente ingresos.
        expect(ready.filter, MovementFilter.income);
        expect(ready.visibleMovements, [ingreso]);

        // El egreso sí fue registrado en el resumen.
        expect(ready.summary.movements.length, 3);

        // El saldo considera todos los movimientos:
        // 100 - 40 - 10 = 50.
        expect(ready.summary.balance, 50.00);
      },
    );

    // =====================================================
    // PRUEBA 4: CONSERVAR FILTRO DESPUÉS DE UN ERROR
    // =====================================================

    final repository4 = _FilterTestRepository(
      initialMovements: [ingreso, egreso],
      failToAdd: true,
    );

    blocTest<MovementsBloc, MovementsState>(
      'Conserva el filtro y el historial si falla el registro',
      build: () => MovementsBloc(repository: repository4),

      seed: () => MovementsReady(initialSummary, filter: MovementFilter.income),

      act: (bloc) => bloc.add(MovementAdded(nuevoEgreso)),

      expect: () => [
        MovementsReady(
          initialSummary,
          isSaving: true,
          filter: MovementFilter.income,
        ),
        MovementsFailure(
          MovementsBloc.addFailureMessage,
          summary: initialSummary,
          filter: MovementFilter.income,
        ),
      ],

      verify: (bloc) {
        final failure = bloc.state as MovementsFailure;

        expect(repository4.addCount, 1);
        expect(failure.filter, MovementFilter.income);
        expect(failure.hasPreviousSummary, isTrue);
        expect(failure.summary!.movements.length, 2);
        expect(failure.summary!.balance, 60.00);
      },
    );

    // =====================================================
    // PRUEBA 5: CONSERVAR FILTRO EN RECARGA EXITOSA
    // =====================================================

    final repository5 = _FilterTestRepository(
      initialMovements: [ingreso, egreso],
    );

    blocTest<MovementsBloc, MovementsState>(
      'Conserva el filtro después de recargar correctamente',
      build: () => MovementsBloc(repository: repository5),

      seed: () =>
          MovementsReady(initialSummary, filter: MovementFilter.expense),

      act: (bloc) => bloc.add(const MovementsStarted()),

      expect: () => [
        const MovementsLoading(),
        MovementsReady(initialSummary, filter: MovementFilter.expense),
      ],

      verify: (bloc) {
        final ready = bloc.state as MovementsReady;

        expect(repository5.loadCount, 1);
        expect(ready.filter, MovementFilter.expense);
        expect(ready.visibleMovements, [egreso]);
        expect(ready.summary.balance, 60.00);
      },
    );

    // =====================================================
    // PRUEBA 6: CONSERVAR FILTRO EN RECARGA FALLIDA
    // =====================================================

    final repository6 = _FilterTestRepository(
      initialMovements: [ingreso, egreso],
      failToLoad: true,
    );

    blocTest<MovementsBloc, MovementsState>(
      'Conserva el filtro y resumen si falla una recarga',
      build: () => MovementsBloc(repository: repository6),

      seed: () => MovementsReady(initialSummary, filter: MovementFilter.income),

      act: (bloc) => bloc.add(const MovementsStarted()),

      expect: () => [
        const MovementsLoading(),
        MovementsFailure(
          MovementsBloc.loadFailureMessage,
          summary: initialSummary,
          filter: MovementFilter.income,
        ),
      ],

      verify: (bloc) {
        final failure = bloc.state as MovementsFailure;

        expect(repository6.loadCount, 1);
        expect(failure.filter, MovementFilter.income);
        expect(failure.hasPreviousSummary, isTrue);
        expect(failure.summary!.balance, 60.00);
        expect(failure.summary!.movements.length, 2);
      },
    );
  });
}
