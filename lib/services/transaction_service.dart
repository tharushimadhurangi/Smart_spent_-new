import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/transaction_model.dart';

class TransactionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==========================================
  // USER TRANSACTION COLLECTION
  // ==========================================

  CollectionReference<Map<String, dynamic>> _collection(
    String userId,
  ) {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID is required');
    }

    if (_auth.currentUser?.uid != userId) {
      throw StateError('Unauthorized user');
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('transactions');
  }

  // ==========================================
  // VALIDATE TRANSACTION
  // ==========================================

  void _validateTransaction(TransactionItem item) {
    if (item.id.trim().isEmpty) {
      throw ArgumentError('Transaction ID is required');
    }

    if (item.title.trim().isEmpty) {
      throw ArgumentError('Transaction title is required');
    }

    if (!item.amount.isFinite || item.amount <= 0) {
      throw ArgumentError('Enter a valid amount');
    }

    if (item.categoryId.trim().isEmpty) {
      throw ArgumentError('Category is required');
    }
  }

  // ==========================================
  // CONVERT TO FIRESTORE
  // ==========================================

  Map<String, dynamic> _toFirestore(
    TransactionItem item,
    String userId,
  ) {
    return {
      ...item.toJson(),
      'id': item.id,
      'userId': userId,
      'date': Timestamp.fromDate(item.date),
      'createdAt': Timestamp.fromDate(
        item.createdAt,
      ),
      'category': item.categoryId,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // ==========================================
  // CONVERT FROM FIRESTORE
  // ==========================================

  TransactionItem _fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final raw = doc.data();

    if (raw == null) {
      throw StateError('Transaction data not found');
    }

    final data = <String, dynamic>{
      ...raw,
      'id': doc.id,
    };

    final date = data['date'];

    if (date is Timestamp) {
      data['date'] = date.toDate().toIso8601String();
    } else if (date is DateTime) {
      data['date'] = date.toIso8601String();
    }

    final createdAt = data['createdAt'];

    if (createdAt is Timestamp) {
      data['createdAt'] = createdAt.toDate().toIso8601String();
    } else if (createdAt is DateTime) {
      data['createdAt'] = createdAt.toIso8601String();
    } else if (createdAt == null) {
      data['createdAt'] = data['date'];
    }

    data['categoryId'] ??= data['category'];
    data['description'] ??= data['title'];

    return TransactionItem.fromJson(data);
  }

  // ==========================================
  // PROTECT AUTOMATIC BILL EXPENSES
  // ==========================================

  bool _isBillPayment(
    Map<String, dynamic> data,
    String id,
  ) {
    return data['source'] == 'bill_payment' || id.startsWith('bill_payment_');
  }

  void _checkManualTransaction(String id) {
    if (id.startsWith('bill_payment_')) {
      throw StateError(
        'Manage this payment from the Bills page.',
      );
    }
  }

  // ==========================================
  // REAL-TIME TRANSACTION LISTENER
  // ==========================================

  Stream<List<TransactionItem>> watchTransactions(
    String userId,
  ) {
    return _collection(userId).snapshots().map((snapshot) {
      final transactions = snapshot.docs.map(_fromFirestore).toList();

      transactions.sort(
        (a, b) => b.date.compareTo(a.date),
      );

      return transactions;
    });
  }

  // ==========================================
  // GET ALL TRANSACTIONS
  // ==========================================

  Future<List<TransactionItem>> getTransactions(
    String userId,
  ) async {
    final snapshot = await _collection(userId).get();

    final transactions = snapshot.docs.map(_fromFirestore).toList();

    transactions.sort(
      (a, b) => b.date.compareTo(a.date),
    );

    return transactions;
  }

  // ==========================================
  // GET TRANSACTION BY ID
  // ==========================================

  Future<TransactionItem?> getTransactionById(
    String userId,
    String transactionId,
  ) async {
    final doc = await _collection(userId).doc(transactionId).get();

    if (!doc.exists) {
      return null;
    }

    return _fromFirestore(doc);
  }

  // ==========================================
  // ADD TRANSACTION
  // ==========================================

  Future<void> addTransaction(
    String userId,
    TransactionItem item,
  ) async {
    _validateTransaction(item);
    _checkManualTransaction(item.id);

    final ref = _collection(userId).doc(item.id);

    await _firestore.runTransaction(
      (transaction) async {
        final snapshot = await transaction.get(ref);

        if (snapshot.exists) {
          throw StateError(
            'Transaction already exists',
          );
        }

        transaction.set(
          ref,
          _toFirestore(item, userId),
        );
      },
    );
  }

  // ==========================================
  // UPDATE TRANSACTION
  // ==========================================

  Future<void> updateTransaction(
    String userId,
    TransactionItem item,
  ) async {
    _validateTransaction(item);
    _checkManualTransaction(item.id);

    final ref = _collection(userId).doc(item.id);

    await _firestore.runTransaction(
      (transaction) async {
        final snapshot = await transaction.get(ref);

        if (!snapshot.exists) {
          throw StateError(
            'Transaction not found',
          );
        }

        if (_isBillPayment(
          snapshot.data()!,
          item.id,
        )) {
          throw StateError(
            'Manage this payment from the Bills page.',
          );
        }

        transaction.update(
          ref,
          _toFirestore(item, userId),
        );
      },
    );
  }

  // ==========================================
  // DELETE TRANSACTION
  // ==========================================

  Future<void> deleteTransaction(
    String userId,
    String transactionId,
  ) async {
    _checkManualTransaction(transactionId);

    final ref = _collection(userId).doc(transactionId);

    await _firestore.runTransaction(
      (transaction) async {
        final snapshot = await transaction.get(ref);

        if (!snapshot.exists) {
          return;
        }

        if (_isBillPayment(
          snapshot.data()!,
          transactionId,
        )) {
          throw StateError(
            'Undo this payment from the Bills page.',
          );
        }

        transaction.delete(ref);
      },
    );
  }

  // ==========================================
  // RESTORE DELETED TRANSACTION
  // ==========================================

  Future<void> restoreTransaction(
    String userId,
    TransactionItem item,
  ) async {
    await addTransaction(userId, item);
  }

  // ==========================================
  // MIGRATE LOCAL DATA TO FIREBASE
  // ==========================================

  Future<void> migrateLocalTransactions(
    String userId,
    List<TransactionItem> localTransactions,
  ) async {
    final collection = _collection(userId);

    for (final item in localTransactions) {
      _validateTransaction(item);

      // Bill payments must be managed by BillService.
      if (item.id.startsWith('bill_payment_')) {
        continue;
      }

      final ref = collection.doc(item.id);

      await _firestore.runTransaction(
        (transaction) async {
          final snapshot = await transaction.get(ref);

          // Do not overwrite existing Firebase data.
          if (!snapshot.exists) {
            transaction.set(
              ref,
              _toFirestore(item, userId),
            );
          }
        },
      );
    }
  }
}
