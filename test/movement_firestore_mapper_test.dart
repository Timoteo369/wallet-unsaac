import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  test('toMap convierte DateTime a Timestamp y no duplica el ID', () {
    final date = DateTime(2026, 11, 2);
    final movement = Movement(
      id: 'tx-001',
      title: 'Sueldo',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: date,
    );
    final map = MovementFirestoreMapper.toMap(movement);
    expect(
      map.keys,
      unorderedEquals(['title', 'category', 'amount', 'type', 'date']),
    );
    expect(map['date'], isA<Timestamp>());
    expect((map['date']! as Timestamp).toDate(), date);
    expect(map['type'], 'income');
  });

  test('fromMap reconstruye el ID del documento y la fecha', () {
    final date = DateTime(2026, 11, 6);
    final movement = MovementFirestoreMapper.fromMap('tx-005', {
      'title': 'Pasajes',
      'category': 'Transporte',
      'amount': 48,
      'type': 'expense',
      'date': Timestamp.fromDate(date),
    });
    expect(movement.id, 'tx-005');
    expect(movement.amount, 48);
    expect(movement.type, MovementType.expense);
    expect(movement.date, date);
  });

  test('fromMap tolera campos faltantes sin romper la lista', () {
    final movement = MovementFirestoreMapper.fromMap(
      'tx-x',
      <String, dynamic>{},
    );
    expect(movement.id, 'tx-x');
    expect(movement.title, 'Sin título');
    expect(movement.category, 'Sin categoría');
    expect(movement.amount, 0);
    expect(movement.type, MovementType.expense);
    expect(movement.date.millisecondsSinceEpoch, 0);
  });
}
