import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/bank_account_model.dart';

class BankAccountService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==========================================
  // CURRENT USER
  // ==========================================

  String get userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not logged in.');
    }

    return user.uid;
  }

  // ==========================================
  // FIREBASE COLLECTION
  // ==========================================

  CollectionReference<Map<String, dynamic>> get _accountsCollection {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('bank_accounts');
  }

  // ==========================================
  // DOUBLE BALANCE VALIDATION
  // ==========================================

  double _normalizeBalance(num amount) {
    final double balance = amount.toDouble();

    if (!balance.isFinite) {
      throw ArgumentError('Invalid bank account balance.');
    }

    return balance;
  }

  // ==========================================
  // VALIDATION
  // ==========================================

  void _validateId(String id) {
    if (id.trim().isEmpty || id.contains('/')) {
      throw ArgumentError('Invalid account ID.');
    }
  }

  void _validateAccount(BankAccount account) {
    _validateId(account.id);

    if (!account.isValid) {
      throw ArgumentError(
        'Invalid bank account details.',
      );
    }

    _normalizeBalance(account.initialBalance);
  }

  // ==========================================
  // GENERATE ACCOUNT ID
  // ==========================================

  String generateAccountId() {
    return _accountsCollection.doc().id;
  }

  // ==========================================
  // ADD BANK ACCOUNT
  // ==========================================

  Future<void> addBankAccount(
    BankAccount account,
  ) async {
    _validateAccount(account);

    final reference = _accountsCollection.doc(account.id);

    final double initialBalance = _normalizeBalance(account.initialBalance);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (snapshot.exists) {
          throw StateError(
            'Bank account already exists.',
          );
        }

        transaction.set(reference, {
          ...account.toMap(),

          // Save balance as double
          'initialBalance': initialBalance,

          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }

  // ==========================================
  // REAL-TIME BANK ACCOUNTS
  // ==========================================

  Stream<List<BankAccount>> getBankAccounts() {
    return _accountsCollection.snapshots().map((snapshot) {
      final accounts = snapshot.docs.map(BankAccount.fromFirestore).toList();

      accounts.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      return accounts;
    });
  }

  // ==========================================
  // FETCH BANK ACCOUNTS ONCE
  // ==========================================

  Future<List<BankAccount>> fetchBankAccounts() async {
    final snapshot = await _accountsCollection.get();

    final accounts = snapshot.docs.map(BankAccount.fromFirestore).toList();

    accounts.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return accounts;
  }

  // ==========================================
  // GET ACCOUNT BY ID
  // ==========================================

  Future<BankAccount?> getBankAccountById(
    String accountId,
  ) async {
    _validateId(accountId);

    final snapshot = await _accountsCollection.doc(accountId).get();

    if (!snapshot.exists) {
      return null;
    }

    return BankAccount.fromFirestore(snapshot);
  }

  // ==========================================
  // UPDATE BANK ACCOUNT
  // ==========================================

  Future<void> updateBankAccount(
    BankAccount account,
  ) async {
    _validateAccount(account);

    final reference = _accountsCollection.doc(account.id);

    final double initialBalance = _normalizeBalance(account.initialBalance);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          throw StateError(
            'Bank account not found.',
          );
        }

        transaction.update(reference, {
          'bankName': account.bankName.trim(),

          'accountName': account.accountName.trim(),

          'accountType': account.accountType.trim(),

          // Update balance as double
          'initialBalance': initialBalance,

          'isActive': account.isActive,

          'notes': account.notes.trim(),

          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }

  // ==========================================
  // DEACTIVATE BANK ACCOUNT
  // ==========================================

  Future<void> deactivateBankAccount(
    String accountId,
  ) async {
    _validateId(accountId);

    await _accountsCollection.doc(accountId).update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // REACTIVATE BANK ACCOUNT
  // ==========================================

  Future<void> activateBankAccount(
    String accountId,
  ) async {
    _validateId(accountId);

    await _accountsCollection.doc(accountId).update({
      'isActive': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // DELETE BANK ACCOUNT
  // ==========================================

  Future<void> deleteBankAccount(
    String accountId,
  ) async {
    // Preserve account records and existing
    // transaction references.

    await deactivateBankAccount(accountId);
  }

  // ==========================================
  // ACTIVE BANK ACCOUNTS
  // ==========================================

  Stream<List<BankAccount>> getActiveBankAccounts() {
    return getBankAccounts().map(
      (accounts) => accounts.where((account) => account.isActive).toList(),
    );
  }

  // ==========================================
  // INACTIVE BANK ACCOUNTS
  // ==========================================

  Stream<List<BankAccount>> getInactiveBankAccounts() {
    return getBankAccounts().map(
      (accounts) => accounts.where((account) => !account.isActive).toList(),
    );
  }

  // ==========================================
  // CHECK DUPLICATE ACCOUNT LABEL
  // ==========================================

  Future<bool> accountExists({
    required String displayLabel,
    String? excludeAccountId,
  }) async {
    final accounts = await fetchBankAccounts();

    final label = displayLabel.trim().toLowerCase();

    return accounts.any(
      (account) =>
          account.id != excludeAccountId &&
          account.displayLabel.trim().toLowerCase() == label,
    );
  }

  // ==========================================
  // MIGRATE LOCAL ACCOUNTS TO FIREBASE
  // ==========================================

  Future<void> migrateLocalBankAccounts(
    List<BankAccount> localAccounts,
  ) async {
    final migrationUserId = userId;

    final collection = _accountsCollection;

    // Validate before starting migration.
    for (final account in localAccounts) {
      _validateAccount(account);
    }

    for (final account in localAccounts) {
      if (_auth.currentUser?.uid != migrationUserId) {
        throw StateError(
          'User changed during migration.',
        );
      }

      final reference = collection.doc(account.id);

      final double initialBalance = _normalizeBalance(account.initialBalance);

      await _firestore.runTransaction<void>(
        (transaction) async {
          final snapshot = await transaction.get(reference);

          // Do not overwrite existing cloud data.
          if (snapshot.exists) {
            return;
          }

          transaction.set(reference, {
            ...account.toMap(),

            // Preserve decimal balance during migration
            'initialBalance': initialBalance,

            'updatedAt': FieldValue.serverTimestamp(),

            'migratedAt': FieldValue.serverTimestamp(),
          });
        },
      );
    }
  }
}
