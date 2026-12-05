import 'package:flutter_test/flutter_test.dart';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  final summary = WalletSummary(movements: const []);

  final movement = Movement(
    id: 'mov_001',
    title: 'Ingreso de prueba',
    category: 'Trabajo',
    amount: 100.00,
    type: MovementType.income,
    date: DateTime(2026, 12, 5),
  );

  final updatedSummary = WalletSummary(movements: [movement]);

  group('MovementsReady.copyWith', () {
    // PRUEBA 1: VALOR PREDETERMINADO.
    test('isSaving es false inicialmente', () {
      final state = MovementsReady(summary);

      expect(state.isSaving, isFalse);
      expect(state.summary, summary);
    });

    // PRUEBA 2: ACTIVAR EL GUARDADO.
    test('Activa isSaving sin modificar el resumen', () {
      final original = MovementsReady(summary);

      final saving = original.copyWith(isSaving: true);

      expect(saving.isSaving, isTrue);
      expect(saving.summary, summary);

      // El estado original permanece inmutable.
      expect(original.isSaving, isFalse);
    });

    // PRUEBA 3: ACTUALIZAR EL RESUMEN.
    test('Actualiza summary conservando isSaving', () {
      final saving = MovementsReady(summary, isSaving: true);

      final updated = saving.copyWith(summary: updatedSummary);

      expect(updated.summary, updatedSummary);
      expect(updated.isSaving, isTrue);

      // El estado original no cambia.
      expect(saving.summary, summary);
    });

    // PRUEBA 4: COMPARACIÓN MEDIANTE EQUATABLE.
    test('Estados con diferente isSaving no son iguales', () {
      final ready = MovementsReady(summary);

      final saving = ready.copyWith(isSaving: true);

      expect(ready, isNot(equals(saving)));

      // Una copia sin cambios debe ser equivalente.
      expect(ready.copyWith(), equals(ready));

      // Al regresar a false, los estados son equivalentes.
      expect(saving.copyWith(isSaving: false), equals(ready));
    });
  });
}
