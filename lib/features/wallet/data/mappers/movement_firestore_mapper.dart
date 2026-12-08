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
  };

  /// La autoría proviene de Auth y las fechas del servidor, no del formulario.
  static Map<String, Object?> toCreateMap(Movement movement, String uid) => {
    ...toMap(movement),
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
    'createdBy': uid,
  };

  /// Conserva autor y fecha originales; migra documentos D3 en su primera edición.
  static Map<String, Object?> toUpdateMap(
    Movement movement,
    String uid,
    Map<String, dynamic> existing,
  ) {
    const auditKeys = ['createdAt', 'updatedAt', 'createdBy'];
    final existingCount = auditKeys.where(existing.containsKey).length;
    if (existingCount != 0 && existingCount != auditKeys.length) {
      throw StateError(
        'El documento tiene metadatos de auditoría incompletos.',
      );
    }
    return {
      ...toMap(movement),
      'updatedAt': FieldValue.serverTimestamp(),
      if (existingCount == 0) ...{
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
      },
    };
  }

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
    final rawCreatedAt = data['createdAt'];
    final rawUpdatedAt = data['updatedAt'];
    final rawCreatedBy = data['createdBy'];
    return Movement(
      id: id,
      title: title.isEmpty ? 'Sin título' : title,
      category: rawCategory is String ? rawCategory : 'Sin categoría',
      amount: rawAmount is num ? rawAmount.toDouble() : 0,
      type: data['type'] == MovementType.income.name
          ? MovementType.income
          : MovementType.expense,
      date: date,
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
      updatedAt: rawUpdatedAt is Timestamp ? rawUpdatedAt.toDate() : null,
      createdBy: rawCreatedBy is String ? rawCreatedBy : null,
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
