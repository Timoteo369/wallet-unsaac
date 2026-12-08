import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';

import 'helpers/authenticated_auth_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio simulado para probar edición y eliminación
/// mientras existe un filtro activo.
///
/// No utiliza Firebase ni servicios externos.
class _FilterActionsRepository implements WalletRepository {
  _FilterActionsRepository(List<Movement> initialMovements)
    : _movements = List<Movement>.of(initialMovements);

  final List<Movement> _movements;

  int loadCount = 0;
  int updateCount = 0;
  int removeCount = 0;

  List<Movement> get movements => List<Movement>.unmodifiable(_movements);

  WalletSummary get _summary =>
      WalletSummary(movements: List<Movement>.unmodifiable(_movements));

  @override
  Future<WalletSummary> loadSummary() async {
    loadCount++;
    return _summary;
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    _movements.add(movement);
    return _summary;
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    updateCount++;

    final index = _movements.indexWhere((item) => item.id == movement.id);

    if (index < 0) {
      throw Exception('Movimiento no encontrado');
    }

    // Reemplazar el movimiento conservando su identidad.
    _movements[index] = movement;

    return _summary;
  }

  @override
  Future<WalletSummary> softDelete(String movementId) =>
      removeMovement(movementId);

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    removeCount++;

    _movements.removeWhere((movement) => movement.id == movementId);

    return _summary;
  }

  @override
  Future<WalletSummary> clearMovements() async {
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
  // =====================================================
  // DATOS DE PRUEBA
  // =====================================================

  final ingreso = Movement(
    id: 'accion_ingreso',
    title: 'Sueldo de prueba',
    category: 'Trabajo',
    amount: 100.00,
    type: MovementType.income,
    date: DateTime(2026, 12, 5),
  );

  final egreso = Movement(
    id: 'accion_egreso',
    title: 'Transporte de prueba',
    category: 'Pasajes',
    amount: 40.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  group('Reto 4 - Acciones con filtros activos', () {
    // =====================================================
    // PRUEBA 1: EDITAR UN INGRESO FILTRADO
    // =====================================================

    testWidgets('Edita un ingreso sin perder el filtro seleccionado', (
      tester,
    ) async {
      // Ampliar el área visible para que Flutter
      // construya los controles y movimientos.
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repository = _FilterActionsRepository([ingreso, egreso]);

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: authenticatedAuthRepository(),
          repository: repository,
        ),
      );

      await tester.pumpAndSettle();

      // Saldo inicial: 100 - 40 = 60.
      final balanceAmount = find.byKey(const Key('balance_amount'));

      expect(tester.widget<Text>(balanceAmount).data, 'S/ 60.00');

      // =================================================
      // 1. SELECCIONAR EL FILTRO INGRESOS
      // =================================================

      final incomeFilter = find.byKey(const Key('movement_filter_income'));

      await tester.tap(incomeFilter);
      await tester.pumpAndSettle();

      expect(tester.widget<ChoiceChip>(incomeFilter).selected, isTrue);

      // El ingreso se muestra.
      expect(
        find.byKey(const Key('movement_amount_accion_ingreso')),
        findsOneWidget,
      );

      // El egreso queda oculto por el filtro.
      expect(
        find.byKey(const Key('movement_amount_accion_egreso')),
        findsNothing,
      );

      // =================================================
      // 2. ABRIR EL FORMULARIO DE EDICIÓN
      // =================================================

      await tester.tap(find.byKey(const Key('edit_movement_accion_ingreso')));

      await tester.pumpAndSettle();

      expect(find.text('Editar movimiento'), findsOneWidget);

      // =================================================
      // 3. MODIFICAR EL TÍTULO Y EL MONTO
      // =================================================

      await tester.enterText(
        find.byKey(const Key('movement_title')),
        'Sueldo editado',
      );

      await tester.enterText(
        find.byKey(const Key('movement_amount')),
        '150.00',
      );

      // Guardar los cambios mediante el formulario.
      await tester.ensureVisible(find.byKey(const Key('movement_save')));
      await tester.tap(find.byKey(const Key('movement_save')));

      await tester.pumpAndSettle();

      // =================================================
      // 4. COMPROBAR LA ACTUALIZACIÓN
      // =================================================

      // El repositorio recibió una actualización.
      expect(repository.updateCount, 1);

      // El nuevo título aparece en pantalla.
      expect(find.text('Sueldo editado'), findsOneWidget);

      // El título anterior ya no aparece.
      expect(find.text('Sueldo de prueba'), findsNothing);

      // Comprobar los datos realmente almacenados.
      final updatedIncome = repository.movements.firstWhere(
        (movement) => movement.id == ingreso.id,
      );

      expect(updatedIncome.title, 'Sueldo editado');
      expect(updatedIncome.amount, 150.00);
      expect(updatedIncome.type, MovementType.income);

      // El saldo debe actualizarse:
      // 150 - 40 = 110.
      expect(tester.widget<Text>(balanceAmount).data, 'S/ 110.00');

      // =================================================
      // 5. VERIFICAR QUE EL FILTRO SE CONSERVA
      // =================================================

      expect(tester.widget<ChoiceChip>(incomeFilter).selected, isTrue);

      // El ingreso editado sigue visible.
      expect(
        find.byKey(const Key('movement_amount_accion_ingreso')),
        findsOneWidget,
      );

      // El egreso sigue oculto, pero no se eliminó.
      expect(
        find.byKey(const Key('movement_amount_accion_egreso')),
        findsNothing,
      );

      expect(repository.movements.length, 2);
      expect(repository.loadCount, 1);
    });

    // =====================================================
    // PRUEBA 2: ELIMINAR UN EGRESO FILTRADO
    // =====================================================

    testWidgets('Elimina un egreso y mantiene activo el filtro', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      addTearDown(() => tester.binding.setSurfaceSize(null));

      final repository = _FilterActionsRepository([ingreso, egreso]);

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: authenticatedAuthRepository(),
          repository: repository,
        ),
      );

      await tester.pumpAndSettle();

      final balanceAmount = find.byKey(const Key('balance_amount'));

      // Saldo inicial: 100 - 40 = 60.
      expect(tester.widget<Text>(balanceAmount).data, 'S/ 60.00');

      // =================================================
      // 1. SELECCIONAR EL FILTRO EGRESOS
      // =================================================

      final expenseFilter = find.byKey(const Key('movement_filter_expense'));

      await tester.tap(expenseFilter);
      await tester.pumpAndSettle();

      expect(tester.widget<ChoiceChip>(expenseFilter).selected, isTrue);

      // Solo debe mostrarse el egreso.
      expect(
        find.byKey(const Key('movement_amount_accion_egreso')),
        findsOneWidget,
      );

      expect(
        find.byKey(const Key('movement_amount_accion_ingreso')),
        findsNothing,
      );

      // =================================================
      // 2. ELIMINAR EL EGRESO VISIBLE
      // =================================================

      await tester.tap(find.byKey(const Key('delete_movement_accion_egreso')));

      await tester.pumpAndSettle();
      expect(find.text('Eliminar movimiento'), findsOneWidget);
      expect(repository.removeCount, 0);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(repository.removeCount, 0);
      expect(
        find.byKey(const Key('movement_amount_accion_egreso')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('delete_movement_accion_egreso')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('delete_confirm')));
      await tester.pumpAndSettle();

      // =================================================
      // 3. COMPROBAR LA ELIMINACIÓN
      // =================================================

      expect(repository.removeCount, 1);

      // El egreso eliminado ya no existe.
      expect(
        repository.movements.any((movement) => movement.id == egreso.id),
        isFalse,
      );

      // El ingreso original se conserva.
      expect(repository.movements.length, 1);
      expect(repository.movements.first, ingreso);

      // El saldo se actualiza:
      // 100 - 0 = 100.
      expect(tester.widget<Text>(balanceAmount).data, 'S/ 100.00');

      // =================================================
      // 4. COMPROBAR EL FILTRO VACÍO
      // =================================================

      // El filtro Egresos permanece seleccionado.
      expect(tester.widget<ChoiceChip>(expenseFilter).selected, isTrue);

      // No existen egresos para mostrar.
      expect(find.byKey(const Key('movement_filter_empty')), findsOneWidget);

      expect(find.text('No hay movimientos para este filtro.'), findsOneWidget);

      // =================================================
      // 5. VOLVER AL FILTRO TODOS
      // =================================================

      await tester.tap(find.byKey(const Key('movement_filter_all')));

      await tester.pumpAndSettle();

      // El ingreso continúa disponible.
      expect(
        find.byKey(const Key('movement_amount_accion_ingreso')),
        findsOneWidget,
      );

      // El egreso eliminado no debe reaparecer.
      expect(
        find.byKey(const Key('movement_amount_accion_egreso')),
        findsNothing,
      );

      // El filtro vacío ya no es necesario.
      expect(find.byKey(const Key('movement_filter_empty')), findsNothing);

      // Los cambios de filtro no recargan el repositorio.
      expect(repository.loadCount, 1);
    });
  });
}
