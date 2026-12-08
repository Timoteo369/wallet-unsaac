import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Operaciones de papelera para repositorios que admiten borrado lógico.
abstract interface class TrashRepository {
  Stream<List<Movement>> watchTrash();
  Future<List<Movement>> loadTrash();
  Future<WalletSummary> restoreMovement(String id);
}
