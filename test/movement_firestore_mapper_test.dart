import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

void main() {
  final auditMovement = Movement(
    id: 'tx-audit',
    title: 'Beca',
    category: 'Ingresos',
    amount: 30,
    type: MovementType.income,
    date: DateTime(2026, 12, 7),
    createdBy: 'uid-falsificado',
    createdAt: DateTime(2020),
  );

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
    expect(movement.createdAt, isNull);
    expect(movement.updatedAt, isNull);
    expect(movement.createdBy, isNull);
  });

  test('toCreateMap usa UID autenticado y fechas del servidor', () {
    final map = MovementFirestoreMapper.toCreateMap(auditMovement, 'uid-real');
    expect(
      map.keys,
      unorderedEquals([
        'title',
        'category',
        'amount',
        'type',
        'date',
        'createdAt',
        'updatedAt',
        'createdBy',
      ]),
    );
    expect(map['createdBy'], 'uid-real');
    expect(map['createdAt'], isA<FieldValue>());
    expect(map['updatedAt'], isA<FieldValue>());
    expect(map.containsKey('id'), isFalse);
  });

  test('toUpdateMap conserva autor y creación de documento auditado', () {
    final original = Timestamp.fromDate(DateTime(2026, 12, 1));
    final map = MovementFirestoreMapper.toUpdateMap(auditMovement, 'uid-real', {
      'createdAt': original,
      'updatedAt': original,
      'createdBy': 'uid-real',
    });
    expect(map.containsKey('createdAt'), isFalse);
    expect(map.containsKey('createdBy'), isFalse);
    expect(map['updatedAt'], isA<FieldValue>());
  });

  test('toUpdateMap migra documento D3 sin inventar fecha original', () {
    final map = MovementFirestoreMapper.toUpdateMap(
      auditMovement,
      'uid-real',
      <String, dynamic>{'title': 'Beca'},
    );
    expect(map['createdAt'], isA<FieldValue>());
    expect(map['updatedAt'], isA<FieldValue>());
    expect(map['createdBy'], 'uid-real');
  });

  test('fromMap recupera metadatos auditados y conserva ID', () {
    final created = DateTime(2026, 12, 7, 10);
    final updated = DateTime(2026, 12, 7, 11);
    final movement = MovementFirestoreMapper.fromMap('tx-original', {
      'date': Timestamp.fromDate(created),
      'createdAt': Timestamp.fromDate(created),
      'updatedAt': Timestamp.fromDate(updated),
      'createdBy': 'uid-real',
    });
    expect(movement.id, 'tx-original');
    expect(movement.createdAt, created);
    expect(movement.updatedAt, updated);
    expect(movement.createdBy, 'uid-real');
  });

  test('toUpdateMap rechaza metadatos de auditoría incompletos', () {
    expect(
      () => MovementFirestoreMapper.toUpdateMap(auditMovement, 'uid-real', {
        'createdAt': Timestamp.now(),
      }),
      throwsStateError,
    );
  });
}
