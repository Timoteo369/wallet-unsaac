import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Resumen financiero que consume la pantalla principal.
///
/// Los totales se calculan en el dominio, no en la interfaz:
/// así la misma lógica sirve para la pantalla, las pruebas
/// y, más adelante, Firestore.
///
/// Extiende Equatable para comparar resúmenes por valor.
class WalletSummary extends Equatable {
  const WalletSummary({required this.movements});

  final List<Movement> movements;

  /// Calcula el total de ingresos.
  double get income => movements
      .where((movement) => !movement.isDeleted && movement.isIncome)
      .fold(0, (total, movement) => total + movement.amount);

  /// Calcula el total de egresos.
  double get expenses => movements
      .where((movement) => !movement.isDeleted && !movement.isIncome)
      .fold(0, (total, movement) => total + movement.amount);

  /// Calcula el saldo disponible.
  double get balance => income - expenses;

  /// Comprueba si no existen movimientos.
  bool get isEmpty => movements.isEmpty;

  /// Permite comparar resúmenes según sus movimientos.
  @override
  List<Object?> get props => [movements];
}
