import 'package:equatable/equatable.dart';

/// Tipo de movimiento financiero.
enum MovementType { income, expense }

/// Movimiento individual de la billetera.
///
/// `amount` siempre es positivo; el signo se deriva del [type].
/// Esta decisión evita inconsistencias al sumar y simplifica
/// el cálculo del saldo.
///
/// Extiende Equatable para comparar movimientos por sus valores.
class Movement extends Equatable {
  const Movement({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
    this.deletedAt,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  /// Fecha de creación registrada por Firestore; ausente en documentos antiguos.
  final DateTime? createdAt;

  /// Fecha de última escritura registrada por Firestore.
  final DateTime? updatedAt;

  /// UID del autor original; ausente en documentos anteriores a la auditoría.
  final String? createdBy;

  /// Indica si el movimiento es un ingreso.
  bool get isIncome => type == MovementType.income;

  /// Devuelve el monto con signo según el tipo.
  double get signedAmount => isIncome ? amount : -amount;

  /// Crea un movimiento actualizado conservando su identificador.
  ///
  /// Los campos que no se proporcionan mantienen su valor original.
  /// El id no se puede modificar mediante copyWith.
  Movement copyWith({
    String? title,
    String? category,
    double? amount,
    MovementType? type,
    DateTime? date,
    DateTime? deletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) {
    return Movement(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  /// Atributos que participan en la comparación por valor.
  @override
  List<Object?> get props => [
    id,
    title,
    category,
    amount,
    type,
    date,
    deletedAt,
    createdAt,
    updatedAt,
    createdBy,
  ];
}
