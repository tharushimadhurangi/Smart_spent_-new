import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../models/bank_account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../services/transaction_storage.dart';

enum TimePeriodFilter {
  allTime,
  today,
  thisWeek,
  thisMonth,
}

class TransactionProvider extends ChangeNotifier {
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
  StreamSubscription<User?>? _authSub;

  TransactionProvider({bool listenToAuth = true}) {
    _init(listenToAuth: listenToAuth);
  }

  bool get _isFirebaseReady {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _init({required bool listenToAuth}) {
    User? initialUser;
    if (listenToAuth && _isFirebaseReady) {
      initialUser = FirebaseAuth.instance.currentUser;
      _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
        final nextUid = user?.uid;
        final nextEmail = user?.email;
        final nextName = user?.displayName;
        if (nextUid != _currentUserId ||
            nextName != _currentUserName ||
            nextEmail != _currentUserEmail) {
          _syncUser(user);
          _loadFromStorage();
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

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  bool get isLoading => _isLoading;
  bool get isBalanceVisible => _isBalanceVisible;
  double get weeklyBudget => _weeklyBudget;
  String? get currentUserId => _currentUserId;
  String? get currentUserEmail => _currentUserEmail;
  String? get currentUserPhotoUrl => _currentUserPhotoUrl;

  void toggleBalanceVisibility() {
    _isBalanceVisible = !_isBalanceVisible;
    notifyListeners();
  }

  void setBalanceVisible(bool visible) {
    if (_isBalanceVisible == visible) return;
    _isBalanceVisible = visible;
    notifyListeners();
  }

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

  Future<void> updateDisplayName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    if (_isFirebaseReady) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await user.updateDisplayName(trimmed);
        await user.reload();
      }
    }
    _currentUserName = trimmed;
    notifyListeners();
  }

  List<TransactionItem> get transactions {
    final list = List<TransactionItem>.from(_transactions);
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<BankAccount> get bankAccounts => List.unmodifiable(_bankAccounts);

  List<TransactionCategory> get customCategories =>
      List.unmodifiable(_customCategories);

  List<TransactionCategory> categoriesFor(TransactionType type) {
    return type == TransactionType.income
        ? TransactionCategory.incomeCategories
        : TransactionCategory.expenseCategories;
  }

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
    final targetAcc = findBankAccountByLabel(paymentMethod);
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
      (sum, acc) => sum + acc.initialBalance,
    );
  }

  double get totalBankAccountsBalance {
    return _bankAccounts.fold<double>(
      0.0,
      (sum, acc) => sum + currentBalanceFor(acc),
    );
  }

  Future<void> _loadFromStorage() async {
    _isLoading = true;
    notifyListeners();

    try {
      _transactions = await TransactionStorage.loadTransactions(
        userId: _currentUserId,
      );
      _bankAccounts = await TransactionStorage.loadBankAccounts(
        userId: _currentUserId,
      );
      _customCategories = await TransactionStorage.loadCustomCategories(
        userId: _currentUserId,
      );
      TransactionCategory.setCustomCategories(_customCategories);
    } catch (e) {
      debugPrint('Error loading transactions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setWeeklyBudget(double budget) {
    _weeklyBudget = budget;
    notifyListeners();
  }

  // Calculations
  double get totalIncome {
    return _transactions
        .where((t) => t.isIncome)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get totalExpenses {
    return _transactions
        .where((t) => t.isExpense)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get availableBalance {
    return initialBankAccountsBalance + totalIncome - totalExpenses;
  }

  List<TransactionItem> get incomeTransactions {
    final list = _transactions.where((t) => t.isIncome).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<TransactionItem> get expenseTransactions {
    final list = _transactions.where((t) => t.isExpense).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  List<TransactionItem> recentTransactions([int limit = 3]) {
    final sorted = transactions;
    if (sorted.length <= limit) return sorted;
    return sorted.sublist(0, limit);
  }

  // Filter by Time Period
  List<TransactionItem> filterByPeriod(
    List<TransactionItem> items,
    TimePeriodFilter period,
  ) {
    if (period == TimePeriodFilter.allTime) return items;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (period) {
      case TimePeriodFilter.today:
        return items.where((t) {
          final txDate = DateTime(t.date.year, t.date.month, t.date.day);
          return txDate == today;
        }).toList();

      case TimePeriodFilter.thisWeek:
        final daysFromMonday = now.weekday - 1;
        final monday = today.subtract(Duration(days: daysFromMonday));
        return items.where((t) {
          return t.date.isAfter(monday.subtract(const Duration(seconds: 1)));
        }).toList();

      case TimePeriodFilter.thisMonth:
        final firstOfMonth = DateTime(now.year, now.month, 1);
        return items.where((t) {
          return t.date
              .isAfter(firstOfMonth.subtract(const Duration(seconds: 1)));
        }).toList();

      case TimePeriodFilter.allTime:
        return items;
    }
  }

  double get currentWeekExpenses {
    final weekItems =
        filterByPeriod(expenseTransactions, TimePeriodFilter.thisWeek);
    return weekItems.fold(0.0, (sum, t) => sum + t.amount);
  }

  double get weeklySpendPercentage {
    if (_weeklyBudget <= 0) return 0.0;
    final ratio = currentWeekExpenses / _weeklyBudget;
    return ratio.clamp(0.0, 1.0);
  }

  Map<String, double> get expenseBreakdownByCategory {
    final Map<String, double> map = {};
    for (final tx in expenseTransactions) {
      map[tx.categoryId] = (map[tx.categoryId] ?? 0.0) + tx.amount;
    }
    return map;
  }

  Map<String, double> get incomeBreakdownByCategory {
    final Map<String, double> map = {};
    for (final tx in incomeTransactions) {
      map[tx.categoryId] = (map[tx.categoryId] ?? 0.0) + tx.amount;
    }
    return map;
  }

  // CRUD Operations
  Future<void> addTransaction(TransactionItem item) async {
    final scopedItem = (_currentUserId != null && _currentUserId!.isNotEmpty)
        ? item.copyWith(userId: _currentUserId)
        : item;
    _transactions.insert(0, scopedItem);
    notifyListeners();
    await TransactionStorage.saveTransactions(
      _transactions,
      userId: _currentUserId,
    );
  }

  Future<void> updateTransaction(TransactionItem item) async {
    final index = _transactions.indexWhere((t) => t.id == item.id);
    if (index != -1) {
      _transactions[index] = item;
      notifyListeners();
      await TransactionStorage.saveTransactions(
        _transactions,
        userId: _currentUserId,
      );
    }
  }

  Future<void> deleteTransaction(String id) async {
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
    await TransactionStorage.saveTransactions(
      _transactions,
      userId: _currentUserId,
    );
  }

  Future<void> restoreTransaction(
    TransactionItem item,
    int originalIndex,
  ) async {
    if (originalIndex >= 0 && originalIndex <= _transactions.length) {
      _transactions.insert(originalIndex, item);
    } else {
      _transactions.add(item);
    }
    notifyListeners();
    await TransactionStorage.saveTransactions(
      _transactions,
      userId: _currentUserId,
    );
  }

  Future<bool> addBankAccount(BankAccount account) async {
    final cleanBank = account.bankName.trim();
    final cleanName = account.accountName.trim();
    if (cleanBank.isEmpty) return false;

    final candidate = account.copyWith(
      bankName: cleanBank,
      accountName: cleanName.isEmpty ? cleanBank : cleanName,
    );

    final exists = _bankAccounts.any(
      (a) =>
          a.displayLabel.toLowerCase() == candidate.displayLabel.toLowerCase(),
    );
    if (exists) return false;

    _bankAccounts = [candidate, ..._bankAccounts];
    notifyListeners();
    await TransactionStorage.saveBankAccounts(
      _bankAccounts,
      userId: _currentUserId,
    );
    return true;
  }

  Future<bool> updateBankAccount(BankAccount updated) async {
    final index = _bankAccounts.indexWhere((a) => a.id == updated.id);
    if (index == -1) return false;

    final previousLabel = _bankAccounts[index].displayLabel;
    final nextList = List<BankAccount>.from(_bankAccounts);
    nextList[index] = updated;
    _bankAccounts = nextList;

    // Keep linked transactions attached if the account label was renamed.
    final nextLabel = updated.displayLabel;
    var txUpdated = false;
    if (previousLabel.toLowerCase() != nextLabel.toLowerCase()) {
      for (var i = 0; i < _transactions.length; i++) {
        if (_transactions[i].paymentMethod.trim().toLowerCase() ==
            previousLabel.toLowerCase()) {
          _transactions[i] =
              _transactions[i].copyWith(paymentMethod: nextLabel);
          txUpdated = true;
        }
      }
    }

    notifyListeners();
    await TransactionStorage.saveBankAccounts(
      _bankAccounts,
      userId: _currentUserId,
    );
    if (txUpdated) {
      await TransactionStorage.saveTransactions(
        _transactions,
        userId: _currentUserId,
      );
    }
    return true;
  }

  Future<void> removeBankAccount(String accountId) async {
    _bankAccounts = _bankAccounts.where((a) => a.id != accountId).toList();
    notifyListeners();
    await TransactionStorage.saveBankAccounts(
      _bankAccounts,
      userId: _currentUserId,
    );
  }

  Future<TransactionCategory?> addCustomCategory({
    required String name,
    required TransactionType type,
    IconData? icon,
    Color? color,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;

    final existing = categoriesFor(type).any(
      (c) => c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (existing) return null;

    final category = TransactionCategory(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      icon: icon ?? TransactionCategory.customIconPalette.first,
      color: color ??
          (type == TransactionType.income
              ? const Color(0xFF16834A)
              : const Color(0xFFD63737)),
      type: type,
      isCustom: true,
    );

    _customCategories = [..._customCategories, category];
    TransactionCategory.setCustomCategories(_customCategories);
    notifyListeners();
    await TransactionStorage.saveCustomCategories(
      _customCategories,
      userId: _currentUserId,
    );
    return category;
  }

  Future<void> removeCustomCategory(String id) async {
    _customCategories = _customCategories.where((c) => c.id != id).toList();
    TransactionCategory.setCustomCategories(_customCategories);
    notifyListeners();
    await TransactionStorage.saveCustomCategories(
      _customCategories,
      userId: _currentUserId,
    );
  }

  TransactionItem? getById(String id) {
    try {
      return _transactions.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }
}
