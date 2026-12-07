import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/transaction_model.dart';

class TransactionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(
    String userId,
  ) {
    if (userId.trim().isEmpty) {
      throw StateError('User is not logged in.');
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('transactions');
  }

  // Convert transaction to Firestore data

  Map<String, dynamic> _toFirestore(
    TransactionItem item,
    String userId,
  ) {
    return {
      ...item.toJson(),
      'userId': userId,
      'date': Timestamp.fromDate(item.date),
      'createdAt': Timestamp.fromDate(
        item.createdAt,
      ),
      'category': item.categoryId,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Convert Firestore document to TransactionItem

  TransactionItem _fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = Map<String, dynamic>.from(
      doc.data()!,
    );

    data['id'] = doc.id;

    final date = data['date'];

    if (date is Timestamp) {
      data['date'] = date.toDate().toIso8601String();
    }

    final createdAt = data['createdAt'];

    if (createdAt is Timestamp) {
      data['createdAt'] = createdAt.toDate().toIso8601String();
    }

    return TransactionItem.fromJson(data);
  }

  // Real-time transaction synchronization

  Stream<List<TransactionItem>> watchTransactions(
    String userId,
  ) {
    return _collection(userId)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(_fromFirestore).toList(),
        );
  }

  // Get transactions once

  Future<List<TransactionItem>> getTransactions(
    String userId,
  ) async {
    final snapshot =
        await _collection(userId).orderBy('date', descending: true).get();

    return snapshot.docs.map(_fromFirestore).toList();
  }

  // Add new transaction

  Future<void> addTransaction(
    String userId,
    TransactionItem item,
  ) async {
    await _collection(userId).doc(item.id).set(
          _toFirestore(item, userId),
        );
  }

  // Update transaction

  Future<void> updateTransaction(
    String userId,
    TransactionItem item,
  ) async {
    await _collection(userId).doc(item.id).update(
          _toFirestore(item, userId),
        );
  }

  // Delete transaction

  Future<void> deleteTransaction(
    String userId,
    String transactionId,
  ) async {
    await _collection(userId).doc(transactionId).delete();
  }

  // Restore deleted transaction

  Future<void> restoreTransaction(
    String userId,
    TransactionItem item,
  ) async {
    await addTransaction(userId, item);
  }

  // Import existing local transactions.
  // Existing cloud records will not be overwritten.

  Future<void> migrateLocalTransactions(
    String userId,
    List<TransactionItem> transactions,
  ) async {
    for (final item in transactions) {
      final reference = _collection(userId).doc(item.id);

      await _firestore.runTransaction<void>(
        (transaction) async {
          final existing = await transaction.get(reference);

          if (!existing.exists) {
            transaction.set(
              reference,
              _toFirestore(item, userId),
            );
          }
        },
      );
    }
  }
}
