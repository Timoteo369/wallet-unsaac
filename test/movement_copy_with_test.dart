import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final original = Movement(
    id: 'mov_001',
    title: 'Almuerzo',
    category: 'Alimentación',
    amount: 50.00,
    type: MovementType.expense,
    date: DateTime(2026, 12, 5),
  );

  group('Movement.copyWith', () {
    test('Actualiza campos sin modificar el identificador', () {
      final updated = original.copyWith(
        title: 'Almuerzo corregido',
        amount: 35.00,
      );

      expect(updated.id, 'mov_001');
      expect(updated.title, 'Almuerzo corregido');
      expect(updated.amount, 35.00);

      // Los atributos no proporcionados se conservan.
      expect(updated.category, original.category);
      expect(updated.type, original.type);
      expect(updated.date, original.date);

      // El objeto original permanece intacto.
      expect(original.amount, 50.00);
    });

    test('Sin parámetros conserva todos los valores', () {
      final copy = original.copyWith();

      expect(copy, equals(original));
      expect(copy.id, original.id);
    });

    test('Permite actualizar categoría, tipo y fecha', () {
      final newDate = DateTime(2026, 12, 6);

      final updated = original.copyWith(
        category: 'Trabajo',
        type: MovementType.income,
        date: newDate,
      );

      expect(updated.id, original.id);
      expect(updated.category, 'Trabajo');
      expect(updated.type, MovementType.income);
      expect(updated.date, newDate);
    });
  });
}
