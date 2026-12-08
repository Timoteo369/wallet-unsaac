import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/month_range.dart';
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
          snapshot.docs
              .map(MovementFirestoreMapper.fromSnapshot)
              .where((movement) => !movement.isDeleted),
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
  Stream<WalletSummary> watchMonth(DateTime month) async* {
    final uid = await _uid();
    final range = MonthRange.forMonth(month);
    final query = _transactions(uid)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(range.start))
        .where('date', isLessThan: Timestamp.fromDate(range.endExclusive))
        .orderBy('date', descending: true);
    yield* query.snapshots().map(_summary);
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    final uid = await _uid();
    await _transactions(
      uid,
    ).doc(movement.id).set(MovementFirestoreMapper.toMap(movement));
    return _summary(await _ordered(uid).get());
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    final uid = await _uid();
    await _transactions(
      uid,
    ).doc(movement.id).update(MovementFirestoreMapper.toMap(movement));
    return _summary(await _ordered(uid).get());
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    return softDelete(movementId);
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    final uid = await _uid();
    final reference = _transactions(uid).doc(movementId);
    final snapshot = await reference.get();
    if (snapshot.exists && snapshot.data()?['deletedAt'] == null) {
      await reference.update({'deletedAt': FieldValue.serverTimestamp()});
    }
    return _summary(await _ordered(uid).get());
  }

  @override
  Future<WalletSummary> clearMovements() async {
    final uid = await _uid();
    final collection = _transactions(uid);
    final documents = (await collection.get()).docs
        .where((document) => document.data()['deletedAt'] == null)
        .toList();
    for (var offset = 0; offset < documents.length; offset += 450) {
      final batch = _firestore.batch();
      for (final document in documents.skip(offset).take(450)) {
        batch.update(document.reference, {
          'deletedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
    return _summary(await _ordered(uid).get());
  }
}
