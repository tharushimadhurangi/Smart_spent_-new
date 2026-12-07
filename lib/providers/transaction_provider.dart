import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bank_account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

import '../services/transaction_storage.dart';
import '../services/transaction_service.dart';

enum TimePeriodFilter {
  allTime,
  today,
  thisWeek,
  thisMonth,
}

class TransactionProvider extends ChangeNotifier {
  // ==========================================
  // VARIABLES
  // ==========================================

  List<TransactionItem> _transactions = [];

  List<BankAccount> _bankAccounts = [];

  List<TransactionCategory> _customCategories = [];

  bool _isLoading = true;

  bool _isBalanceVisible = false;

  double _weeklyBudget = 20000.00;

  String? _currentUserId;

  String? _currentUserName;

  String? _currentUserEmail;

  String? _currentUserPhotoUrl;

  String? _firebaseError;

  bool _disposed = false;

  int _loadVersion = 0;

  TransactionService? _service;

  TransactionService get _transactionService =>
      _service ??= TransactionService();

  StreamSubscription<User?>? _authSub;

  StreamSubscription<List<TransactionItem>>? _transactionSub;

  // ==========================================
  // CONSTRUCTOR
  // ==========================================

  TransactionProvider({
    bool listenToAuth = true,
  }) {
    _init(listenToAuth: listenToAuth);
  }

  bool get _isFirebaseReady {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  bool get _useFirebase => _currentUserId != null && _isFirebaseReady;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // ==========================================
  // FIREBASE AUTHENTICATION
  // ==========================================

  void _init({
    required bool listenToAuth,
  }) {
    User? initialUser;

    if (listenToAuth && _isFirebaseReady) {
      initialUser = FirebaseAuth.instance.currentUser;

      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        if (_disposed) return;

        final previousUid = _currentUserId;

        _syncUser(user);

        if (previousUid != _currentUserId) {
          _loadFromStorage();
        } else {
          _notify();
        }
      });
    }

    _syncUser(initialUser);

    _loadFromStorage();
  }

  void _syncUser(User? user) {
    _currentUserId = user?.uid;

    _currentUserName = user?.displayName;

    _currentUserEmail = user?.email;

    _currentUserPhotoUrl = user?.photoURL;
  }

  // ==========================================
  // GETTERS
  // ==========================================

  bool get isLoading => _isLoading;

  bool get isBalanceVisible => _isBalanceVisible;

  double get weeklyBudget => _weeklyBudget;

  String? get currentUserId => _currentUserId;

  String? get currentUserEmail => _currentUserEmail;

  String? get currentUserPhotoUrl => _currentUserPhotoUrl;

  String? get firebaseError => _firebaseError;

  String get currentUserName {
    final display = _currentUserName?.trim();

    if (display != null && display.isNotEmpty) {
      return display;
    }

    final email = _currentUserEmail?.trim();

    if (email != null && email.contains('@')) {
      final raw = email.split('@').first;

      if (raw.isNotEmpty) {
        return raw[0].toUpperCase() + raw.substring(1);
      }
    }

    return 'User';
  }

  // ==========================================
  // BALANCE VISIBILITY
  // ==========================================

  void toggleBalanceVisibility() {
    _isBalanceVisible = !_isBalanceVisible;

    _notify();
  }

  void setBalanceVisible(bool visible) {
    if (_isBalanceVisible == visible) return;

    _isBalanceVisible = visible;

    _notify();
  }

  // ==========================================
  // UPDATE USER PROFILE
  // ==========================================

  Future<void> updateDisplayName(
    String newName,
  ) async {
    final trimmed = newName.trim();

    if (trimmed.isEmpty) return;

    final userId = _currentUserId;

    if (_isFirebaseReady) {
      final user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        await user.updateDisplayName(trimmed);

        await user.reload();
      }
    }

    if (_disposed || userId != _currentUserId) {
      return;
    }

    _currentUserName = trimmed;

    _notify();
  }

  // ==========================================
  // TRANSACTION LISTS
  // ==========================================

  List<TransactionItem> get transactions {
    final list = List<TransactionItem>.from(_transactions);

    list.sort(
      (a, b) => b.date.compareTo(a.date),
    );

    return list;
  }

  List<BankAccount> get bankAccounts => List.unmodifiable(_bankAccounts);

  List<TransactionCategory> get customCategories =>
      List.unmodifiable(_customCategories);

  List<TransactionCategory> categoriesFor(
    TransactionType type,
  ) {
    return type == TransactionType.income
        ? TransactionCategory.incomeCategories
        : TransactionCategory.expenseCategories;
  }

  // ==========================================
  // BANK ACCOUNT BALANCE
  // ==========================================

  double currentBalanceFor(BankAccount account) {
    final label = account.displayLabel.toLowerCase();

    double balance = account.initialBalance;

    for (final tx in _transactions) {
      if (tx.paymentMethod.trim().toLowerCase() == label) {
        balance += tx.isIncome ? tx.amount : -tx.amount;
      }
    }

    return balance;
  }

  double get initialBankAccountsBalance {
    return _bankAccounts.fold<double>(
      0.0,
      (total, account) => total + account.initialBalance,
    );
  }

  double get totalBankAccountsBalance {
    return _bankAccounts.fold<double>(
      0.0,
      (total, account) => total + currentBalanceFor(account),
    );
  }

  // ==========================================
  // LOAD LOCAL AND FIREBASE DATA
  // ==========================================

  Future<void> _loadFromStorage() async {
    if (_disposed) return;

    final version = ++_loadVersion;

    final userId = _currentUserId;

    final previousSub = _transactionSub;

    _transactionSub = null;

    _isLoading = true;

    _firebaseError = null;

    _transactions = [];

    _bankAccounts = [];

    _customCategories = [];

    TransactionCategory.setCustomCategories([]);

    _notify();

    bool isCurrent() {
      return !_disposed && version == _loadVersion && userId == _currentUserId;
    }

    try {
      await previousSub?.cancel();

      if (!isCurrent()) return;

      // Load existing local transactions.

      final localTransactions = await TransactionStorage.loadTransactions(
        userId: userId,
      );

      // Load local bank accounts.

      final accounts = await TransactionStorage.loadBankAccounts(
        userId: userId,
      );

      // Load local custom categories.

      final categories = await TransactionStorage.loadCustomCategories(
        userId: userId,
      );

      if (!isCurrent()) return;

      _bankAccounts = accounts;

      _customCategories = categories;

      TransactionCategory.setCustomCategories(
        _customCategories,
      );

      // Guest mode uses local storage.

      if (userId == null || !_isFirebaseReady) {
        _transactions = localTransactions;

        _isLoading = false;

        _notify();

        return;
      }

      // ======================================
      // MIGRATE EXISTING LOCAL DATA
      // ======================================

      final prefs = await SharedPreferences.getInstance();

      final migrationKey = 'smartspent_firestore_migrated_$userId';

      if (!isCurrent()) return;

      final migrated = prefs.getBool(migrationKey) ?? false;

      if (!migrated) {
        await _transactionService.migrateLocalTransactions(
          userId,
          localTransactions,
        );

        if (!isCurrent()) return;

        await prefs.setBool(
          migrationKey,
          true,
        );
      }

      if (!isCurrent()) return;

      // ======================================
      // REAL-TIME FIREBASE STREAM
      // ======================================

      _transactionSub = _transactionService.watchTransactions(userId).listen(
        (items) {
          if (!isCurrent()) return;

          _transactions = items;

          _isLoading = false;

          _firebaseError = null;

          _notify();

          debugPrint(
            'Firebase transactions loaded: '
            '${items.length}',
          );
        },
        onError: (Object error) {
          if (!isCurrent()) return;

          _firebaseError = error.toString();

          _isLoading = false;

          debugPrint(
            'Firestore stream error: $error',
          );

          _notify();
        },
      );
    } catch (error) {
      if (!isCurrent()) return;

      _firebaseError = error.toString();

      _isLoading = false;

      debugPrint(
        'Error loading transactions: $error',
      );

      _notify();
    }
  }

  // Reload Firebase data manually.

  Future<void> refreshTransactions() async {
    await _loadFromStorage();
  }

  // ==========================================
  // WEEKLY BUDGET
  // ==========================================

  void setWeeklyBudget(double budget) {
    if (!budget.isFinite || budget < 0) return;

    _weeklyBudget = budget;

    _notify();
  }

  // ==========================================
  // FINANCIAL CALCULATIONS
  // ==========================================

  double get totalIncome {
    return _transactions.where((item) => item.isIncome).fold<double>(
          0.0,
          (total, item) => total + item.amount,
        );
  }

  double get totalExpenses {
    return _transactions.where((item) => item.isExpense).fold<double>(
          0.0,
          (total, item) => total + item.amount,
        );
  }

  double get availableBalance {
    return initialBankAccountsBalance + totalIncome - totalExpenses;
  }

  double get netSavings {
    return totalIncome - totalExpenses;
  }

  double get savingsRate {
    if (totalIncome <= 0) return 0.0;

    return netSavings / totalIncome * 100;
  }

  // ==========================================
  // INCOME TRANSACTIONS
  // ==========================================

  List<TransactionItem> get incomeTransactions {
    final list = _transactions.where((item) => item.isIncome).toList();

    list.sort(
      (a, b) => b.date.compareTo(a.date),
    );

    return list;
  }

  // ==========================================
  // EXPENSE TRANSACTIONS
  // ==========================================

  List<TransactionItem> get expenseTransactions {
    final list = _transactions.where((item) => item.isExpense).toList();

    list.sort(
      (a, b) => b.date.compareTo(a.date),
    );

    return list;
  }

  // ==========================================
  // RECENT TRANSACTIONS
  // ==========================================

  List<TransactionItem> recentTransactions([
    int limit = 3,
  ]) {
    if (limit <= 0) return [];

    final sorted = transactions;

    if (sorted.length <= limit) {
      return sorted;
    }

    return sorted.sublist(0, limit);
  }

  // ==========================================
  // TIME PERIOD FILTER
  // ==========================================

  List<TransactionItem> filterByPeriod(
    List<TransactionItem> items,
    TimePeriodFilter period,
  ) {
    if (period == TimePeriodFilter.allTime) {
      return items;
    }

    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    late DateTime startDate;

    late DateTime endDate;

    switch (period) {
      case TimePeriodFilter.today:
        startDate = today;

        endDate = DateTime(
          today.year,
          today.month,
          today.day + 1,
        );

        break;

      case TimePeriodFilter.thisWeek:
        startDate = DateTime(
          today.year,
          today.month,
          today.day - (today.weekday - 1),
        );

        endDate = DateTime(
          startDate.year,
          startDate.month,
          startDate.day + 7,
        );

        break;

      case TimePeriodFilter.thisMonth:
        startDate = DateTime(
          now.year,
          now.month,
          1,
        );

        endDate = DateTime(
          now.year,
          now.month + 1,
          1,
        );

        break;

      case TimePeriodFilter.allTime:
        return items;
    }

    return items.where((item) {
      return !item.date.isBefore(startDate) && item.date.isBefore(endDate);
    }).toList();
  }

  // ==========================================
  // WEEKLY EXPENSES
  // ==========================================

  double get currentWeekExpenses {
    final weekItems = filterByPeriod(
      expenseTransactions,
      TimePeriodFilter.thisWeek,
    );

    return weekItems.fold<double>(
      0.0,
      (total, item) => total + item.amount,
    );
  }

  double get weeklySpendPercentage {
    if (_weeklyBudget <= 0) return 0.0;

    final ratio = currentWeekExpenses / _weeklyBudget;

    return ratio.clamp(0.0, 1.0).toDouble();
  }

  // ==========================================
  // EXPENSE CATEGORY BREAKDOWN
  // ==========================================

  Map<String, double> get expenseBreakdownByCategory {
    final Map<String, double> map = {};

    for (final tx in expenseTransactions) {
      map[tx.categoryId] = (map[tx.categoryId] ?? 0.0) + tx.amount;
    }

    return map;
  }

  // ==========================================
  // INCOME CATEGORY BREAKDOWN
  // ==========================================

  Map<String, double> get incomeBreakdownByCategory {
    final Map<String, double> map = {};

    for (final tx in incomeTransactions) {
      map[tx.categoryId] = (map[tx.categoryId] ?? 0.0) + tx.amount;
    }

    return map;
  }

  // ==========================================
  // FIREBASE ERROR HANDLING
  // ==========================================

  Future<void> _runFirebaseOperation(
    Future<void> Function() operation,
  ) async {
    final version = _loadVersion;

    final userId = _currentUserId;

    try {
      await operation();

      if (!_disposed && version == _loadVersion && userId == _currentUserId) {
        _firebaseError = null;

        _notify();
      }
    } catch (error) {
      if (!_disposed && version == _loadVersion && userId == _currentUserId) {
        _firebaseError = error.toString();

        _notify();
      }

      debugPrint(
        'Firebase operation failed: $error',
      );

      rethrow;
    }
  }

  void clearFirebaseError() {
    _firebaseError = null;

    _notify();
  }

  void _checkReady() {
    if (_disposed || _isLoading) {
      throw StateError(
        'Transactions are not ready yet.',
      );
    }

    if (_currentUserId != null && !_isFirebaseReady) {
      throw StateError(
        'Firebase is not initialized.',
      );
    }
  }

  // ==========================================
  // ADD TRANSACTION
  // ==========================================

  Future<void> addTransaction(
    TransactionItem item,
  ) async {
    _checkReady();

    if (!item.amount.isFinite || item.amount <= 0) {
      throw ArgumentError(
        'Enter a valid transaction amount.',
      );
    }

    final userId = _currentUserId;

    final scopedItem = userId != null ? item.copyWith(userId: userId) : item;

    // Firebase mode.

    if (userId != null && _useFirebase) {
      await _runFirebaseOperation(() async {
        await _transactionService.addTransaction(
          userId,
          scopedItem,
        );
      });

      return;
    }

    // Guest local storage.

    _transactions.removeWhere(
      (tx) => tx.id == scopedItem.id,
    );

    _transactions.insert(0, scopedItem);

    _notify();

    await TransactionStorage.saveTransactions(
      List<TransactionItem>.from(_transactions),
      userId: userId,
    );
  }

  // ==========================================
  // UPDATE TRANSACTION
  // ==========================================

  Future<void> updateTransaction(
    TransactionItem item,
  ) async {
    _checkReady();

    if (!item.amount.isFinite || item.amount <= 0) {
      throw ArgumentError(
        'Enter a valid transaction amount.',
      );
    }

    final userId = _currentUserId;

    if (userId != null && _useFirebase) {
      await _runFirebaseOperation(() async {
        await _transactionService.updateTransaction(
          userId,
          item.copyWith(userId: userId),
        );
      });

      return;
    }

    final index = _transactions.indexWhere(
      (tx) => tx.id == item.id,
    );

    if (index == -1) return;

    _transactions[index] = item;

    _notify();

    await TransactionStorage.saveTransactions(
      List<TransactionItem>.from(_transactions),
      userId: userId,
    );
  }

  // ==========================================
  // DELETE TRANSACTION
  // ==========================================

  Future<void> deleteTransaction(
    String id,
  ) async {
    _checkReady();

    final userId = _currentUserId;

    if (userId != null && _useFirebase) {
      await _runFirebaseOperation(() async {
        await _transactionService.deleteTransaction(
          userId,
          id,
        );
      });

      return;
    }

    _transactions.removeWhere(
      (tx) => tx.id == id,
    );

    _notify();

    await TransactionStorage.saveTransactions(
      List<TransactionItem>.from(_transactions),
      userId: userId,
    );
  }

  // ==========================================
  // RESTORE DELETED TRANSACTION
  // ==========================================

  Future<void> restoreTransaction(
    TransactionItem item,
    int originalIndex,
  ) async {
    _checkReady();

    final userId = _currentUserId;

    if (userId != null && _useFirebase) {
      await _runFirebaseOperation(() async {
        await _transactionService.restoreTransaction(
          userId,
          item.copyWith(userId: userId),
        );
      });

      return;
    }

    _transactions.removeWhere(
      (tx) => tx.id == item.id,
    );

    if (originalIndex >= 0 && originalIndex <= _transactions.length) {
      _transactions.insert(
        originalIndex,
        item,
      );
    } else {
      _transactions.add(item);
    }

    _notify();

    await TransactionStorage.saveTransactions(
      List<TransactionItem>.from(_transactions),
      userId: userId,
    );
  }

  // ==========================================
  // ADD BANK ACCOUNT
  // ==========================================

  Future<bool> addBankAccount(
    BankAccount account,
  ) async {
    _checkReady();

    final userId = _currentUserId;

    final cleanBank = account.bankName.trim();

    final cleanName = account.accountName.trim();

    if (cleanBank.isEmpty) return false;

    final candidate = account.copyWith(
      bankName: cleanBank,
      accountName: cleanName.isEmpty ? cleanBank : cleanName,
    );

    final exists = _bankAccounts.any(
      (account) =>
          account.displayLabel.toLowerCase() ==
          candidate.displayLabel.toLowerCase(),
    );

    if (exists) return false;

    _bankAccounts = [
      candidate,
      ..._bankAccounts,
    ];

    _notify();

    await TransactionStorage.saveBankAccounts(
      List<BankAccount>.from(_bankAccounts),
      userId: userId,
    );

    return true;
  }

  // ==========================================
  // UPDATE BANK ACCOUNT
  // ==========================================

  Future<bool> updateBankAccount(
    BankAccount updated,
  ) async {
    _checkReady();

    final userId = _currentUserId;

    final version = _loadVersion;

    final index = _bankAccounts.indexWhere(
      (account) => account.id == updated.id,
    );

    if (index == -1) return false;

    final duplicate = _bankAccounts.any(
      (account) =>
          account.id != updated.id &&
          account.displayLabel.toLowerCase() ==
              updated.displayLabel.toLowerCase(),
    );

    if (duplicate) return false;

    final previousLabel = _bankAccounts[index].displayLabel;

    final nextLabel = updated.displayLabel;

    final nextList = List<BankAccount>.from(_bankAccounts);

    nextList[index] = updated;

    final linkedTransactions = <TransactionItem>[];

    if (previousLabel != nextLabel) {
      for (final tx in _transactions) {
        if (tx.paymentMethod.trim().toLowerCase() ==
            previousLabel.toLowerCase()) {
          linkedTransactions.add(
            tx.copyWith(
              paymentMethod: nextLabel,
            ),
          );
        }
      }
    }

    // Update linked Firebase transactions.

    if (linkedTransactions.isNotEmpty && userId != null && _useFirebase) {
      await _runFirebaseOperation(() async {
        const batchSize = 450;

        for (int offset = 0;
            offset < linkedTransactions.length;
            offset += batchSize) {
          final batch = FirebaseFirestore.instance.batch();

          final chunk = linkedTransactions.skip(offset).take(batchSize);

          for (final tx in chunk) {
            final reference = FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .collection('transactions')
                .doc(tx.id);

            batch.update(reference, {
              'paymentMethod': nextLabel,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }

          await batch.commit();
        }
      });
    }

    if (_disposed || version != _loadVersion || userId != _currentUserId) {
      return false;
    }

    // Update local bank account.

    _bankAccounts = nextList;

    // Update local guest transactions.

    if (!_useFirebase && linkedTransactions.isNotEmpty) {
      final updates = {
        for (final tx in linkedTransactions) tx.id: tx,
      };

      _transactions = _transactions.map((tx) {
        return updates[tx.id] ?? tx;
      }).toList();

      await TransactionStorage.saveTransactions(
        List<TransactionItem>.from(_transactions),
        userId: userId,
      );
    }

    await TransactionStorage.saveBankAccounts(
      nextList,
      userId: userId,
    );

    _notify();

    return true;
  }

  // ==========================================
  // REMOVE BANK ACCOUNT
  // ==========================================

  Future<void> removeBankAccount(
    String accountId,
  ) async {
    _checkReady();

    final userId = _currentUserId;

    _bankAccounts = _bankAccounts
        .where(
          (account) => account.id != accountId,
        )
        .toList();

    _notify();

    await TransactionStorage.saveBankAccounts(
      List<BankAccount>.from(_bankAccounts),
      userId: userId,
    );
  }

  // ==========================================
  // ADD CUSTOM CATEGORY
  // ==========================================

  Future<TransactionCategory?> addCustomCategory({
    required String name,
    required TransactionType type,
    IconData? icon,
    Color? color,
  }) async {
    _checkReady();

    final userId = _currentUserId;

    final trimmed = name.trim();

    if (trimmed.isEmpty) return null;

    final existing = categoriesFor(type).any(
      (category) => category.name.toLowerCase() == trimmed.toLowerCase(),
    );

    if (existing) return null;

    final category = TransactionCategory(
      id: 'custom_'
          '${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      icon: icon ?? TransactionCategory.customIconPalette.first,
      color: color ??
          (type == TransactionType.income
              ? const Color(0xFF16834A)
              : const Color(0xFFD63737)),
      type: type,
      isCustom: true,
    );

    _customCategories = [
      ..._customCategories,
      category,
    ];

    TransactionCategory.setCustomCategories(
      _customCategories,
    );

    _notify();

    await TransactionStorage.saveCustomCategories(
      List<TransactionCategory>.from(
        _customCategories,
      ),
      userId: userId,
    );

    return category;
  }

  // ==========================================
  // REMOVE CUSTOM CATEGORY
  // ==========================================

  Future<void> removeCustomCategory(
    String id,
  ) async {
    _checkReady();

    final userId = _currentUserId;

    _customCategories = _customCategories
        .where(
          (category) => category.id != id,
        )
        .toList();

    TransactionCategory.setCustomCategories(
      _customCategories,
    );

    _notify();

    await TransactionStorage.saveCustomCategories(
      List<TransactionCategory>.from(
        _customCategories,
      ),
      userId: userId,
    );
  }

  // ==========================================
  // FIND TRANSACTION BY ID
  // ==========================================

  TransactionItem? getById(String id) {
    try {
      return _transactions.firstWhere(
        (tx) => tx.id == id,
      );
    } catch (_) {
      return null;
    }
  }

  // ==========================================
  // DISPOSE STREAMS
  // ==========================================

  @override
  void dispose() {
    _disposed = true;

    _loadVersion++;

    _authSub?.cancel();

    _transactionSub?.cancel();

    super.dispose();
  }
}
