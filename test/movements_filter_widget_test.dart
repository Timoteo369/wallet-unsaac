import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';

import 'helpers/authenticated_auth_repository.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio simulado para comprobar los filtros visuales.
///
/// Los datos se almacenan únicamente en memoria.
/// No se realizan solicitudes de red ni consultas a Firebase.
class _FilterWidgetRepository implements WalletRepository {
  _FilterWidgetRepository(List<Movement> initialMovements)
    : _movements = List<Movement>.of(initialMovements);

  final List<Movement> _movements;

  /// Contador para comprobar que filtrar no consulta el repositorio.
  int loadCount = 0;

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
  Future<WalletSummary> softDelete(String movementId) =>
      removeMovement(movementId);

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    _movements.removeWhere((movement) => movement.id == movementId);
    return _summary;
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    final index = _movements.indexWhere((item) => item.id == movement.id);

    if (index >= 0) {
      _movements[index] = movement;
    }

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
    id: 'filtro_ingreso',
    title: 'Ingreso de prueba',
    category: 'Trabajo',
    amount: 100.00,
    type: MovementType.income,
    date: DateTime(2026, 12, 5),
  );

  final egreso = Movement(
    id: 'filtro_egreso',
    title: 'Egreso de prueba',
    category: 'Transporte',
    amount: 40.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  group('Reto 4 - Pruebas de interfaz de filtros', () {
    // =====================================================
    // PRUEBA 1: TODOS, INGRESOS Y EGRESOS
    // =====================================================

    testWidgets(
      'Los filtros muestran los movimientos correctos sin cambiar el saldo',
      (tester) async {
        // Ampliar el área de prueba para visualizar
        // los filtros y los movimientos simultáneamente.
        await tester.binding.setSurfaceSize(const Size(800, 1400));

        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Preparar un ingreso y un egreso.
        final repository = _FilterWidgetRepository([ingreso, egreso]);

        // Inyectar el repositorio simulado.
        await tester.pumpWidget(
          WalletApp(
            firebaseStatus: const FirebaseStatus.notConfigured(),
            authRepository: authenticatedAuthRepository(),
            repository: repository,
          ),
        );

        await tester.pumpAndSettle();

        // Identificar los tres controles de filtrado.
        final allFilter = find.byKey(const Key('movement_filter_all'));

        final incomeFilter = find.byKey(const Key('movement_filter_income'));

        final expenseFilter = find.byKey(const Key('movement_filter_expense'));

        // Identificar los dos movimientos.
        final incomeAmount = find.byKey(
          const Key('movement_amount_filtro_ingreso'),
        );

        final expenseAmount = find.byKey(
          const Key('movement_amount_filtro_egreso'),
        );

        // Identificar el saldo principal.
        final balanceAmount = find.byKey(const Key('balance_amount'));

        // Registrar cuántas consultas iniciales se hicieron.
        final initialLoadCount = repository.loadCount;

        // =====================================================
        // 1. VERIFICAR FILTRO TODOS
        // =====================================================

        expect(allFilter, findsOneWidget);
        expect(incomeFilter, findsOneWidget);
        expect(expenseFilter, findsOneWidget);

        // Ambos movimientos deben mostrarse.
        expect(incomeAmount, findsOneWidget);
        expect(expenseAmount, findsOneWidget);

        // Saldo: 100 - 40 = 60.
        expect(tester.widget<Text>(balanceAmount).data, 'S/ 60.00');

        // El filtro inicial debe ser Todos.
        expect(tester.widget<ChoiceChip>(allFilter).selected, isTrue);

        // =====================================================
        // 2. SELECCIONAR INGRESOS
        // =====================================================

        await tester.tap(incomeFilter);
        await tester.pumpAndSettle();

        // Debe quedar seleccionado Ingresos.
        expect(tester.widget<ChoiceChip>(incomeFilter).selected, isTrue);

        // Mostrar únicamente el ingreso.
        expect(incomeAmount, findsOneWidget);
        expect(expenseAmount, findsNothing);

        // El saldo continúa siendo 60.
        expect(tester.widget<Text>(balanceAmount).data, 'S/ 60.00');

        // =====================================================
        // 3. SELECCIONAR EGRESOS
        // =====================================================

        await tester.tap(expenseFilter);
        await tester.pumpAndSettle();

        expect(tester.widget<ChoiceChip>(expenseFilter).selected, isTrue);

        // Mostrar únicamente el egreso.
        expect(incomeAmount, findsNothing);
        expect(expenseAmount, findsOneWidget);

        // El saldo debe permanecer intacto.
        expect(tester.widget<Text>(balanceAmount).data, 'S/ 60.00');

        // =====================================================
        // 4. REGRESAR A TODOS
        // =====================================================

        await tester.tap(allFilter);
        await tester.pumpAndSettle();

        expect(tester.widget<ChoiceChip>(allFilter).selected, isTrue);

        // Ambos movimientos vuelven a mostrarse.
        expect(incomeAmount, findsOneWidget);
        expect(expenseAmount, findsOneWidget);

        // El saldo original no ha cambiado.
        expect(tester.widget<Text>(balanceAmount).data, 'S/ 60.00');

        // =====================================================
        // 5. VERIFICAR QUE NO HUBO CONSULTAS ADICIONALES
        // =====================================================

        expect(repository.loadCount, initialLoadCount);
      },
    );

    // =====================================================
    // PRUEBA 2: FILTRO SIN RESULTADOS
    // =====================================================

    testWidgets('Muestra un mensaje cuando el filtro no tiene movimientos', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));

      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Preparar un historial que contiene solo ingresos.
      final repository = _FilterWidgetRepository([ingreso]);

      await tester.pumpWidget(
        WalletApp(
          firebaseStatus: const FirebaseStatus.notConfigured(),
          authRepository: authenticatedAuthRepository(),
          repository: repository,
        ),
      );

      await tester.pumpAndSettle();

      // Seleccionar Egresos.
      await tester.tap(find.byKey(const Key('movement_filter_expense')));

      await tester.pumpAndSettle();

      // No existe ningún egreso registrado.
      expect(find.byKey(const Key('movement_filter_empty')), findsOneWidget);

      expect(find.text('No hay movimientos para este filtro.'), findsOneWidget);

      // El ingreso no debe aparecer en la lista filtrada.
      expect(
        find.byKey(const Key('movement_amount_filtro_ingreso')),
        findsNothing,
      );

      // El saldo sigue considerando el ingreso de 100.
      expect(
        tester.widget<Text>(find.byKey(const Key('balance_amount'))).data,
        'S/ 100.00',
      );

      // Recuperar los movimientos seleccionando Todos.
      await tester.tap(find.byKey(const Key('movement_filter_all')));

      await tester.pumpAndSettle();

      // El ingreso vuelve a estar disponible.
      expect(
        find.byKey(const Key('movement_amount_filtro_ingreso')),
        findsOneWidget,
      );

      // El mensaje de filtro vacío desaparece.
      expect(find.byKey(const Key('movement_filter_empty')), findsNothing);
    });
  });
}
