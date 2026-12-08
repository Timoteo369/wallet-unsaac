import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio de movimientos aislado por UID autenticado.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<String> _uid() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    // Espera el primer resultado de restauración, pero no una futura sesión.
    final restored = await _auth.authStateChanges().first;
    if (restored == null) {
      throw StateError('No hay sesión activa para Firestore.');
    }
    return restored.uid;
  }

  CollectionReference<Map<String, dynamic>> _transactions(String uid) =>
      _firestore.collection('users').doc(uid).collection('transactions');

  Query<Map<String, dynamic>> _ordered(String uid) =>
      _transactions(uid).orderBy('date', descending: true);

  WalletSummary _summary(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      WalletSummary(
        movements: List<Movement>.unmodifiable(
          snapshot.docs.map(MovementFirestoreMapper.fromSnapshot),
        ),
      );

  @override
  Future<WalletSummary> loadSummary() async =>
      _summary(await _ordered(await _uid()).get());

  @override
  Stream<WalletSummary> watchSummary() async* {
    final uid = await _uid();
    yield* _ordered(uid).snapshots().map(_summary);
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    final uid = await _uid();
    await _transactions(
      uid,
    ).doc(movement.id).set(MovementFirestoreMapper.toCreateMap(movement, uid));
    return _summary(await _ordered(uid).get());
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    final uid = await _uid();
    final reference = _transactions(uid).doc(movement.id);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(reference);
      if (!existing.exists || existing.data() == null) {
        throw StateError('No se encontró el movimiento ${movement.id}.');
      }
      transaction.update(
        reference,
        MovementFirestoreMapper.toUpdateMap(movement, uid, existing.data()!),
      );
    });
    return _summary(await _ordered(uid).get());
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).delete();
    return _summary(await _ordered(uid).get());
  }

  @override
  Future<WalletSummary> clearMovements() async {
    final uid = await _uid();
    final collection = _transactions(uid);
    while (true) {
      final page = await collection.limit(450).get();
      if (page.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final document in page.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
    return _summary(await _ordered(uid).get());
  }
}
