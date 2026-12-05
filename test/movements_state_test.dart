import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  group('Igualdad de estados de MovementsBloc', () {
    /// PRUEBA 1: Dos estados iniciales son iguales.
    test('MovementsInitial compara por valor', () {
      expect(const MovementsInitial(), equals(const MovementsInitial()));
    });

    /// PRUEBA 2: Estados de tipos distintos no son iguales.
    test('Initial y Loading son diferentes', () {
      expect(const MovementsInitial(), isNot(equals(const MovementsLoading())));
    });

    /// PRUEBA 3: Dos resúmenes equivalentes generan estados iguales.
    test('MovementsReady compara los movimientos por valor', () {
      Movement crearMovimiento() => Movement(
        id: 'tx-001',
        title: 'Almuerzo',
        category: 'Alimentación',
        amount: 15.0,
        type: MovementType.expense,
        date: DateTime(2026, 11, 11),
      );

      final primerResumen = WalletSummary(movements: [crearMovimiento()]);

      final segundoResumen = WalletSummary(movements: [crearMovimiento()]);

      expect(
        MovementsReady(primerResumen),
        equals(MovementsReady(segundoResumen)),
      );
    });

    /// PRUEBA 4: Un cambio en el resumen altera la igualdad.
    test('MovementsReady detecta resúmenes diferentes', () {
      const resumenVacio = WalletSummary(movements: []);

      final resumenConMovimiento = WalletSummary(
        movements: [
          Movement(
            id: 'tx-002',
            title: 'Beca',
            category: 'Educación',
            amount: 100,
            type: MovementType.income,
            date: DateTime(2026, 11, 11),
          ),
        ],
      );

      expect(
        const MovementsReady(resumenVacio),
        isNot(equals(MovementsReady(resumenConMovimiento))),
      );
    });

    /// PRUEBA 5: El mensaje determina la igualdad del error.
    test('MovementsFailure compara mensajes', () {
      expect(
        const MovementsFailure('Sin conexión'),
        equals(const MovementsFailure('Sin conexión')),
      );

      expect(
        const MovementsFailure('Sin conexión'),
        isNot(equals(const MovementsFailure('Error del servidor'))),
      );
    });
  });
}
