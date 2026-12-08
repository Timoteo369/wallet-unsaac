import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

void main() {
  Movement item(
    String id,
    String title,
    String category,
    MovementType type, {
    DateTime? deletedAt,
  }) => Movement(
    id: id,
    title: title,
    category: category,
    amount: 10,
    type: type,
    date: DateTime(2026, 12, 8),
    deletedAt: deletedAt,
  );

  final sueldo = item(
    'a',
    'Sueldo de Diciembre',
    'Trabajo',
    MovementType.income,
  );
  final pasaje = item('b', 'Pasaje local', 'Transporte', MovementType.expense);
  final bono = item('c', 'Bono', 'Trabajo extra', MovementType.income);
  final eliminado = item(
    'd',
    'Sueldo antiguo',
    'Trabajo',
    MovementType.income,
    deletedAt: DateTime(2026, 12, 9),
  );
  final summary = WalletSummary(movements: [sueldo, pasaje, bono, eliminado]);

  test('busca título y categoría con espacios y mayúsculas normalizados', () {
    expect(MovementsReady(summary, query: '  sUELdo   de  ').visibleMovements, [
      sueldo,
    ]);
    expect(MovementsReady(summary, query: '  trABajo  ').visibleMovements, [
      sueldo,
      bono,
    ]);
    expect(MovementsReady(summary, query: 'local').visibleMovements, [pasaje]);
  });

  test('combina búsqueda y tipo, excluye borrados y conserva saldo', () {
    final state = MovementsReady(
      summary,
      query: 'trabajo',
      filter: MovementFilter.income,
    );
    expect(state.visibleMovements, [sueldo, bono]);
    expect(
      state.copyWith(filter: MovementFilter.expense).visibleMovements,
      isEmpty,
    );
    expect(state.copyWith(query: '').visibleMovements, [sueldo, bono]);
    expect(MovementsReady(summary).visibleMovements, [sueldo, pasaje, bono]);
    expect(state.summary.balance, 10);
    expect(state.summary, same(summary));
  });

  test('búsqueda sin coincidencias y resumen realmente vacío', () {
    expect(
      MovementsReady(summary, query: 'inexistente').visibleMovements,
      isEmpty,
    );
    expect(
      MovementsReady(const WalletSummary(movements: [])).visibleMovements,
      isEmpty,
    );
  });
}
