import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Contrato de la capa de datos.
///
/// La presentación y el dominio dependen de esta abstracción,
/// nunca de una implementación concreta.
///
/// En la Sesión 1 se utiliza una implementación en memoria.
/// Posteriormente podrá sustituirse por Firestore.
abstract interface class WalletRepository {
  /// Observa el resumen y recibe una emisión tras cada cambio.
  Stream<WalletSummary> watchSummary();

  /// Observa únicamente los movimientos del mes indicado.
  Stream<WalletSummary> watchMonth(DateTime month);

  /// Obtiene el resumen financiero completo.
  Future<WalletSummary> loadSummary();

  /// Registra un movimiento y devuelve el resumen actualizado.
  Future<WalletSummary> addMovement(Movement movement);

  /// Elimina un movimiento mediante su identificador.
  ///
  /// Si el identificador no existe, no produce un error.
  /// Devuelve el resumen actualizado.
  Future<WalletSummary> removeMovement(String movementId);

  /// Marca el movimiento como eliminado sin borrar su documento ni su ID.
  Future<WalletSummary> softDelete(String movementId);

  /// Actualiza un movimiento existente conservando su identificador.
  ///
  /// La implementación debe localizar el movimiento mediante su ID,
  /// reemplazarlo sin alterar su posición y devolver el resumen actualizado.
  Future<WalletSummary> updateMovement(Movement movement);

  /// Marca como eliminados todos los movimientos activos del historial.
  ///
  /// Devuelve el resumen actualizado, sin movimientos.
  Future<WalletSummary> clearMovements();
}
