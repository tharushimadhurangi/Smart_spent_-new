import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bank_account_model.dart';
import '../models/bill_model.dart';
import '../models/category_model.dart';
import '../models/notification_model.dart';
import '../models/transaction_model.dart';

import '../services/notification_service.dart';
import '../services/transaction_storage.dart';
import '../services/transaction_service.dart';
import '../services/bank_account_service.dart';
import '../services/category_service.dart';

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

  List<AppNotification> _notifications = [];

  Set<String> _seenNotificationKeys = <String>{};

  bool _notificationsReady = false;

  String? _notificationsUserId;

  List<BillModel>? _pendingBillSync;

  List<Map<String, dynamic>>? _pendingWarrantySync;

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

  BankAccountService? _bankService;
  BankAccountService get _bankAccountService =>
      _bankService ??= BankAccountService();

  StreamSubscription<List<BankAccount>>? _bankSub;
  CategoryService? _categoryServiceInstance;
  CategoryService get _categoryService =>
      _categoryServiceInstance ??= CategoryService();
  StreamSubscription<List<TransactionCategory>>? _categorySub;
  bool _categoriesReady = false;
  String? _categoryStreamError;
  bool _accountsReady = false;
  bool _transactionsReady = false;
  String? _accountStreamError;
  String? _transactionStreamError;

  void _updateReadiness() {
    _isLoading = !_accountsReady || !_transactionsReady || !_categoriesReady;
    _firebaseError =
        _accountStreamError ?? _transactionStreamError ?? _categoryStreamError;
    _notify();
  }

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

  List<BankAccount> get bankAccounts =>
      List.unmodifiable(_bankAccounts.where((account) => account.isActive));

  List<BankAccount> get allBankAccounts => List.unmodifiable(_bankAccounts);

  List<TransactionCategory> get customCategories =>
      List.unmodifiable(_customCategories.where((c) => c.isActive));

  List<TransactionCategory> get allCustomCategories =>
      List.unmodifiable(_customCategories);

  // ==========================================
  // NOTIFICATIONS
  // ==========================================

  List<AppNotification> get notifications {
    final list = List<AppNotification>.from(_notifications);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  List<AppNotification> get unreadNotifications {
    return List.unmodifiable(
      notifications.where((item) => !item.isRead),
    );
  }

  int get unreadNotificationCount =>
      _notifications.where((item) => !item.isRead).length;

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

  BankAccount? findBankAccountByLabel(String label) {
    final clean = label.trim().toLowerCase();
    if (clean.isEmpty) return null;
    for (final acc in _bankAccounts) {
      if (acc.displayLabel.toLowerCase() == clean) {
        return acc;
      }
    }
    return null;
  }

  double availableExpenseLimitFor(
    String paymentMethod, {
    TransactionItem? editingExisting,
  }) {
    final targetAcc = findBankAccountByLabel(paymentMethod);
    double effectiveBalance =
        targetAcc != null ? currentBalanceFor(targetAcc) : availableBalance;

    if (editingExisting != null && editingExisting.isExpense) {
      if (targetAcc == null) {
        effectiveBalance += editingExisting.amount;
      } else if (editingExisting.paymentMethod.trim().toLowerCase() ==
          targetAcc.displayLabel.toLowerCase()) {
        effectiveBalance += editingExisting.amount;
      }
    }

    return effectiveBalance;
  }

  /// Returns an error message if [amount] cannot be spent from [paymentMethod],
  /// or `null` when the balance is sufficient.
  String? validateExpenseBalance({
    required double amount,
    required String paymentMethod,
    TransactionItem? editingExisting,
  }) {
    if (_isLoading || _firebaseError != null) {
      return 'Transaction data is not ready. Please refresh.';
    }
    if (!amount.isFinite || amount <= 0) {
      return 'Enter a valid expense amount.';
    }
    final targetAcc = findBankAccountByLabel(paymentMethod);
    if (targetAcc != null && !targetAcc.isActive) {
      return 'This bank account is inactive.';
    }
    final limit = availableExpenseLimitFor(
      paymentMethod,
      editingExisting: editingExisting,
    );
    final sourceLabel =
        targetAcc != null ? targetAcc.accountName : 'Available Balance';

    if (limit <= 0) {
      return '$sourceLabel is Rs 0.00. Add income or account balance before adding an expense.';
    }
    if (amount > limit + 1e-9) {
      return 'Insufficient $sourceLabel (${TransactionItem.formatCurrency(limit)} available).';
    }
    return null;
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
    final previousBankSub = _bankSub;
    _bankSub = null;
    final previousCategorySub = _categorySub;
    _categorySub = null;
    _categoriesReady = false;
    _categoryStreamError = null;
    _accountsReady = false;
    _transactionsReady = false;
    _accountStreamError = null;
    _transactionStreamError = null;

    _isLoading = true;

    _firebaseError = null;

    _transactions = [];

    _bankAccounts = [];

    _customCategories = [];

    if (_notificationsUserId != userId) {
      _notifications = [];
      _seenNotificationKeys = <String>{};
      _notificationsReady = false;
      _notificationsUserId = userId;
      _pendingBillSync = null;
      _pendingWarrantySync = null;
    }

    TransactionCategory.setCustomCategories([]);

    _notify();

    bool isCurrent() {
      return !_disposed && version == _loadVersion && userId == _currentUserId;
    }

    try {
      await previousSub?.cancel();
      await previousBankSub?.cancel();
      await previousCategorySub?.cancel();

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

      // Load local notifications & deduplication keys.

      final localNotifications = await NotificationService.loadNotifications(
        userId: userId,
      );
      final localSeenKeys = await NotificationService.loadSeenDedupeKeys(
        userId: userId,
      );

      if (!isCurrent()) return;

      _mergeLoadedNotifications(
        localNotifications,
        localSeenKeys,
      );
      _notificationsReady = true;

      if (_pendingBillSync != null) {
        final pendingBills = _pendingBillSync!;
        _pendingBillSync = null;
        await _applyBillNotifications(pendingBills, userId: userId);
      }

      if (_pendingWarrantySync != null) {
        final pendingWarranties = _pendingWarrantySync!;
        _pendingWarrantySync = null;
        await _applyWarrantyNotifications(pendingWarranties, userId: userId);
      }

      if (!isCurrent()) return;

      _bankAccounts = userId == null ? accounts : [];

      _customCategories = userId == null ? categories : [];

      TransactionCategory.setCustomCategories(
        _customCategories,
      );

      // Guest mode uses local storage.

      if (userId == null || !_isFirebaseReady) {
        _transactions = localTransactions;
        _bankAccounts = accounts;
        _customCategories = categories;
        TransactionCategory.setCustomCategories(categories);
        _categoriesReady = true;
        _accountsReady = true;
        _transactionsReady = true;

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

      final bankMigrationKey = 'smartspent_bank_accounts_migrated_$userId';
      if (!(prefs.getBool(bankMigrationKey) ?? false)) {
        await _bankAccountService.migrateLocalBankAccounts(accounts);
        if (!isCurrent()) return;
        await prefs.setBool(bankMigrationKey, true);
      }
      if (!isCurrent()) return;

      final categoryMigrationKey = 'smartspent_categories_migrated_$userId';
      if (!(prefs.getBool(categoryMigrationKey) ?? false)) {
        await _categoryService.migrateLocalCategories(categories);
        if (!isCurrent()) return;
        await prefs.setBool(categoryMigrationKey, true);
      }
      if (!isCurrent()) return;

      _categorySub = _categoryService.getCategories().listen(
        (items) {
          if (!isCurrent()) return;
          _customCategories = items;
          TransactionCategory.setCustomCategories(items);
          _categoriesReady = true;
          _categoryStreamError = null;
          _updateReadiness();
        },
        onError: (Object error) {
          if (!isCurrent()) return;
          _categoriesReady = true;
          _categoryStreamError = error.toString();
          _updateReadiness();
        },
      );

      _bankSub = _bankAccountService.getBankAccounts().listen(
        (items) {
          if (!isCurrent()) return;
          _bankAccounts = items;
          _accountsReady = true;
          _accountStreamError = null;
          _updateReadiness();
        },
        onError: (Object error) {
          if (!isCurrent()) return;
          _accountsReady = true;
          _accountStreamError = error.toString();
          _updateReadiness();
        },
      );

      _transactionSub = _transactionService.watchTransactions(userId).listen(
        (items) {
          if (!isCurrent()) return;

          _transactions = items;

          _transactionsReady = true;
          _transactionStreamError = null;
          _updateReadiness();

          debugPrint(
            'Firebase transactions loaded: '
            '${items.length}',
          );
        },
        onError: (Object error) {
          if (!isCurrent()) return;

          _transactionStreamError = error.toString();
          _transactionsReady = true;
          _updateReadiness();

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
        _firebaseError = _accountStreamError ??
            _transactionStreamError ??
            _categoryStreamError;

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
    _firebaseError =
        _accountStreamError ?? _transactionStreamError ?? _categoryStreamError;

    _notify();
  }

  void _checkReady() {
    if (_disposed ||
        _isLoading ||
        !_accountsReady ||
        !_transactionsReady ||
        !_categoriesReady ||
        _categoryStreamError != null ||
        _accountStreamError != null ||
        _transactionStreamError != null) {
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

    if (item.id.startsWith('bill_payment_')) {
      throw StateError('Manage this payment from the Bills tab.');
    }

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

      if (!_disposed && userId == _currentUserId) {
        await _recordTransactionNotification(scopedItem);
      }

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

    if (!_disposed && userId == _currentUserId) {
      await _recordTransactionNotification(scopedItem);
    }
  }

  // ==========================================
  // UPDATE TRANSACTION
  // ==========================================

  Future<void> updateTransaction(
    TransactionItem item,
  ) async {
    _checkReady();

    if (item.id.startsWith('bill_payment_')) {
      throw StateError('Manage this payment from the Bills tab.');
    }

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

    if (id.startsWith('bill_payment_')) {
      throw StateError('Manage this payment from the Bills tab.');
    }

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

    if (item.id.startsWith('bill_payment_')) {
      throw StateError('Manage this payment from the Bills tab.');
    }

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

    if (exists || !candidate.isValid) return false;

    if (userId != null && _useFirebase) {
      await _runFirebaseOperation(() async {
        await _bankAccountService.addBankAccount(candidate);
      });
      return !_disposed && userId == _currentUserId;
    }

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

    if (!updated.isValid) return false;

    if (userId != null && _useFirebase) {
      // Labels are legacy transaction references. Do not rename in cloud
      // until account-ID based references are implemented.
      if (previousLabel != nextLabel) {
        throw StateError(
          'Account names cannot be changed in cloud mode yet.',
        );
      }
      await _runFirebaseOperation(() async {
        await _bankAccountService.updateBankAccount(updated);
      });
      return !_disposed && version == _loadVersion && userId == _currentUserId;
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

    if (userId != null && _useFirebase) {
      await _runFirebaseOperation(() async {
        await _bankAccountService.deactivateBankAccount(accountId);
      });
      return;
    }

    _bankAccounts = _bankAccounts.map((account) {
      return account.id == accountId
          ? account.copyWith(isActive: false)
          : account;
    }).toList();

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

    final existing =
        TransactionCategory.categoryExists(name: trimmed, type: type);

    if (existing) return null;

    final category = TransactionCategory(
      id: _useFirebase
          ? _categoryService.generateCategoryId()
          : 'custom_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      icon: icon ?? TransactionCategory.customIconPalette.first,
      color: color ??
          (type == TransactionType.income
              ? const Color(0xFF16834A)
              : const Color(0xFFD63737)),
      type: type,
      isCustom: true,
      createdAt: DateTime.now(),
    );

    if (_useFirebase) {
      final version = _loadVersion;
      await _runFirebaseOperation(() => _categoryService.addCategory(category));
      if (_disposed || version != _loadVersion || userId != _currentUserId) {
        return null;
      }
      return category;
    }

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

    await _setCategoryActive(id, false);
  }

  Future<void> activateCustomCategory(String id) async {
    await _setCategoryActive(id, true);
  }

  Future<void> _setCategoryActive(String id, bool active) async {
    _checkReady();
    final userId = _currentUserId;
    if (!_customCategories.any((c) => c.id == id)) {
      throw StateError('Custom category not found.');
    }
    if (_useFirebase) {
      await _runFirebaseOperation(() => active
          ? _categoryService.activateCategory(id)
          : _categoryService.deactivateCategory(id));
      return;
    }
    _customCategories = _customCategories
        .map((c) => c.id == id ? c.copyWith(isActive: active) : c)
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
  // NOTIFICATION MANAGEMENT
  // ==========================================

  void _mergeLoadedNotifications(
    List<AppNotification> loaded,
    Set<String> loadedKeys,
  ) {
    final existingIds = _notifications.map((n) => n.id).toSet();
    final merged = List<AppNotification>.from(_notifications);

    for (final item in loaded) {
      if (!existingIds.contains(item.id)) {
        merged.add(item);
        existingIds.add(item.id);
      }
    }

    merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _notifications = merged;

    final keys = <String>{...loadedKeys, ..._seenNotificationKeys};
    for (final item in merged) {
      final key = item.dedupeKey;
      if (key != null && key.isNotEmpty) {
        keys.add(key);
      }
    }
    _seenNotificationKeys = keys;
  }

  Future<void> _persistNotifications({
    required String? userId,
    bool saveKeys = false,
  }) async {
    final snapshot = List<AppNotification>.from(_notifications);
    final keysSnapshot = Set<String>.from(_seenNotificationKeys);

    await NotificationService.saveNotifications(
      snapshot,
      userId: userId,
    );
    if (saveKeys) {
      await NotificationService.saveSeenDedupeKeys(
        keysSnapshot,
        userId: userId,
      );
    }
  }

  Future<void> _recordTransactionNotification(TransactionItem item) async {
    final notification = item.isIncome
        ? NotificationService.createIncomeNotification(item)
        : NotificationService.createExpenseNotification(item);
    await addNotification(notification);
  }

  Future<void> addNotification(AppNotification notification) async {
    if (_disposed) return;

    final key = notification.dedupeKey;
    if (key != null && key.isNotEmpty) {
      if (_seenNotificationKeys.contains(key) ||
          _notifications.any((n) => n.dedupeKey == key)) {
        return;
      }
      _seenNotificationKeys.add(key);
    }

    _notifications.insert(0, notification);
    _notify();

    await _persistNotifications(
      userId: _currentUserId,
      saveKeys: key != null && key.isNotEmpty,
    );
  }

  Future<void> addBillPaidNotification({
    required String billName,
    required double amount,
    required String paymentMethod,
    DateTime? paidDate,
  }) async {
    await addNotification(
      NotificationService.createBillPaidNotification(
        billName: billName,
        amount: amount,
        paymentMethod: paymentMethod,
        paidDate: paidDate,
      ),
    );
  }

  Future<void> syncBillNotifications(List<BillModel> bills) async {
    if (_disposed) return;
    if (!_notificationsReady) {
      _pendingBillSync = List<BillModel>.from(bills);
      return;
    }
    await _applyBillNotifications(bills, userId: _currentUserId);
  }

  Future<void> _applyBillNotifications(
    List<BillModel> bills, {
    required String? userId,
  }) async {
    if (_disposed || userId != _currentUserId) return;

    var addedAny = false;
    var addedKeys = false;

    for (final bill in bills) {
      if (bill.isPaid) continue;

      if (bill.isOverdue) {
        final item = NotificationService.createBillOverdueNotification(bill);
        final key = item.dedupeKey!;
        if (!_seenNotificationKeys.contains(key) &&
            !_notifications.any((n) => n.dedupeKey == key)) {
          _seenNotificationKeys.add(key);
          _notifications.insert(0, item);
          addedAny = true;
          addedKeys = true;
        }
      } else if (bill.shouldRemind && bill.reminderDate != null) {
        final item = NotificationService.createBillReminderNotification(
          bill,
          reminderDate: bill.reminderDate!,
        );
        final key = item.dedupeKey!;
        if (!_seenNotificationKeys.contains(key) &&
            !_notifications.any((n) => n.dedupeKey == key)) {
          _seenNotificationKeys.add(key);
          _notifications.insert(0, item);
          addedAny = true;
          addedKeys = true;
        }
      }
    }

    if (addedAny) {
      _notify();
      await _persistNotifications(
        userId: userId,
        saveKeys: addedKeys,
      );
    }
  }

  Future<void> syncWarrantyNotifications(
    List<Map<String, dynamic>> warranties,
  ) async {
    if (_disposed) return;
    if (!_notificationsReady) {
      _pendingWarrantySync = warranties
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      return;
    }
    await _applyWarrantyNotifications(warranties, userId: _currentUserId);
  }

  Future<void> _applyWarrantyNotifications(
    List<Map<String, dynamic>> warranties, {
    required String? userId,
  }) async {
    if (_disposed || userId != _currentUserId) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var addedAny = false;
    var addedKeys = false;

    for (final raw in warranties) {
      final id = (raw['id'] ?? '').toString().trim();
      final productName = (raw['productName'] ?? 'Product').toString().trim();
      final expiry = raw['expiryDate'];
      if (id.isEmpty || expiry is! DateTime) continue;

      final endDate = DateTime(expiry.year, expiry.month, expiry.day);
      final diff = endDate.difference(today).inDays;

      AppNotification? item;
      if (diff < 0) {
        item = NotificationService.createWarrantyExpiredNotification(
          id: id,
          productName: productName.isEmpty ? 'Product' : productName,
          expiryDate: expiry,
        );
      } else if (diff <= 30) {
        item = NotificationService.createWarrantyExpiringNotification(
          id: id,
          productName: productName.isEmpty ? 'Product' : productName,
          expiryDate: expiry,
        );
      }

      if (item != null) {
        final key = item.dedupeKey!;
        if (!_seenNotificationKeys.contains(key) &&
            !_notifications.any((n) => n.dedupeKey == key)) {
          _seenNotificationKeys.add(key);
          _notifications.insert(0, item);
          addedAny = true;
          addedKeys = true;
        }
      }
    }

    if (addedAny) {
      _notify();
      await _persistNotifications(
        userId: userId,
        saveKeys: addedKeys,
      );
    }
  }

  Future<void> markNotificationAsRead(String id) async {
    if (_disposed) return;
    final index = _notifications.indexWhere((item) => item.id == id);
    if (index == -1 || _notifications[index].isRead) return;

    _notifications[index] = _notifications[index].copyWith(isRead: true);
    _notify();

    await _persistNotifications(userId: _currentUserId);
  }

  Future<void> markAllNotificationsAsRead() async {
    if (_disposed) return;
    final hasUnread = _notifications.any((item) => !item.isRead);
    if (!hasUnread) return;

    _notifications = _notifications
        .map((item) => item.isRead ? item : item.copyWith(isRead: true))
        .toList();
    _notify();

    await _persistNotifications(userId: _currentUserId);
  }

  Future<void> clearAllNotifications() async {
    if (_disposed) return;
    if (_notifications.isEmpty) return;

    _notifications = [];
    _notify();

    await _persistNotifications(userId: _currentUserId);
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
    _bankSub?.cancel();
    _categorySub?.cancel();

    super.dispose();
  }
}
