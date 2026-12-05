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
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;

  /// Indica si el movimiento es un ingreso.
  bool get isIncome => type == MovementType.income;

  /// Devuelve el monto con signo según el tipo.
  double get signedAmount => isIncome ? amount : -amount;

  /// Atributos que participan en la comparación por valor.
  @override
  List<Object?> get props => [id, title, category, amount, type, date];
}
