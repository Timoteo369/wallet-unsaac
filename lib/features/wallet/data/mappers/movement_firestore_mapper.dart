import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Conversiones entre el dominio y los documentos de Firestore.
abstract final class MovementFirestoreMapper {
  static Map<String, Object?> toMap(Movement movement) => <String, Object?>{
    'title': movement.title,
    'category': movement.category,
    'amount': movement.amount,
    'type': movement.type.name,
    'date': Timestamp.fromDate(movement.date),
    'deletedAt': movement.deletedAt == null
        ? null
        : Timestamp.fromDate(movement.deletedAt!),
  };

  static Movement fromMap(String id, Map<String, dynamic> data) {
    final rawDate = data['date'];
    final DateTime date = switch (rawDate) {
      Timestamp value => value.toDate(),
      String value =>
        DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0),
      _ => DateTime.fromMillisecondsSinceEpoch(0),
    };
    final rawTitle = data['title'];
    final title = rawTitle is String ? rawTitle.trim() : '';
    final rawCategory = data['category'];
    final rawAmount = data['amount'];
    final rawDeletedAt = data['deletedAt'];
    return Movement(
      id: id,
      title: title.isEmpty ? 'Sin título' : title,
      category: rawCategory is String ? rawCategory : 'Sin categoría',
      amount: rawAmount is num ? rawAmount.toDouble() : 0,
      type: data['type'] == MovementType.income.name
          ? MovementType.income
          : MovementType.expense,
      date: date,
      deletedAt: rawDeletedAt is Timestamp ? rawDeletedAt.toDate() : null,
    );
  }

  static Movement fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw StateError('El documento ${snapshot.id} no tiene datos.');
    }
    return fromMap(snapshot.id, data);
  }
}
