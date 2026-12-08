import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:smart_spent_new/models/bill_model.dart';
import '../services/bill_service.dart';

class BillProvider extends ChangeNotifier {
  final BillService _billService = BillService();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<BillModel> _bills = [];

  bool _isLoading = true;
  bool _isSaving = false;
  bool _disposed = false;

  String? _error;
  String? _processingBillId;
  String? _currentUserId;

  StreamSubscription<List<BillModel>>? _billSubscription;
  StreamSubscription<User?>? _authSubscription;

  int _session = 0;
  int _loadVersion = 0;

  // =====================================
  // INITIALIZATION
  // =====================================

  BillProvider() {
    _authSubscription = _auth.authStateChanges().listen(
      (user) {
        if (_disposed) {
          return;
        }

        _session++;
        _loadVersion++;

        _billSubscription?.cancel();
        _billSubscription = null;

        _currentUserId = user?.uid;

        _bills = [];
        _error = null;

        _isLoading = false;
        _isSaving = false;
        _processingBillId = null;

        if (user != null) {
          loadBills();
        } else {
          _refresh();
        }
      },
      onError: (Object error) {
        if (_disposed) {
          return;
        }

        _session++;
        _loadVersion++;

        _billSubscription?.cancel();
        _billSubscription = null;

        _currentUserId = null;
        _bills = [];

        _isLoading = false;
        _isSaving = false;
        _processingBillId = null;

        _error = error.toString();

        _refresh();
      },
    );
  }

  // =====================================
  // GETTERS
  // =====================================

  List<BillModel> get bills => List.unmodifiable(_bills);

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  String? get error => _error;

  String? get processingBillId => _processingBillId;

  bool get isLoggedIn =>
      _currentUserId != null && _currentUserId == _auth.currentUser?.uid;

  bool get hasBills => _bills.isNotEmpty;

  bool isProcessingBill(String billId) {
    return _isSaving && _processingBillId == billId;
  }

  // =====================================
  // FILTERED BILLS
  // =====================================

  List<BillModel> get paidBills {
    return _bills.where((bill) {
      return bill.isPaid;
    }).toList();
  }

  List<BillModel> get unpaidBills {
    return _bills.where((bill) {
      return !bill.isPaid;
    }).toList();
  }

  List<BillModel> get upcomingBills {
    return _bills.where((bill) {
      return bill.isUpcoming;
    }).toList();
  }

  List<BillModel> get overdueBills {
    return _bills.where((bill) {
      return bill.isOverdue;
    }).toList();
  }

  List<BillModel> get dueTodayBills {
    return _bills.where((bill) {
      return bill.isDueToday;
    }).toList();
  }

  List<BillModel> get dueSoonBills {
    return _bills.where((bill) {
      return bill.isDueSoon;
    }).toList();
  }

  List<BillModel> get recurringBills {
    return _bills.where((bill) {
      return bill.isRecurring;
    }).toList();
  }

  List<BillModel> get reminderBills {
    return _bills.where((bill) {
      return bill.shouldRemind;
    }).toList();
  }

  // =====================================
  // TOTAL AMOUNTS
  // =====================================

  double _calculateTotal(
    List<BillModel> items,
  ) {
    return items.fold<double>(
      0.0,
      (total, bill) => total + bill.amount,
    );
  }

  double get totalBills => _calculateTotal(_bills);

  double get totalPaid => _calculateTotal(paidBills);

  double get totalUnpaid => _calculateTotal(unpaidBills);

  double get totalOverdue => _calculateTotal(overdueBills);

  double get totalUpcoming => _calculateTotal(upcomingBills);

  double get totalDueToday => _calculateTotal(dueTodayBills);

  double get totalDueSoon => _calculateTotal(dueSoonBills);

  // Value between 0 and 1
  double get paidPercentage {
    if (totalBills <= 0) {
      return 0.0;
    }

    return (totalPaid / totalBills).clamp(0.0, 1.0).toDouble();
  }

  // Value between 0 and 100
  double get paymentProgress {
    return paidPercentage * 100;
  }

  double get unpaidPercentage {
    if (totalBills <= 0) {
      return 0.0;
    }

    return (totalUnpaid / totalBills).clamp(0.0, 1.0).toDouble();
  }

  // =====================================
  // BILL COUNTS
  // =====================================

  int get totalBillCount => _bills.length;

  int get paidCount => paidBills.length;

  int get unpaidCount => unpaidBills.length;

  int get upcomingCount => upcomingBills.length;

  int get overdueCount => overdueBills.length;

  int get dueTodayCount => dueTodayBills.length;

  int get dueSoonCount => dueSoonBills.length;

  int get reminderCount => reminderBills.length;

  int get recurringCount => recurringBills.length;

  // =====================================
  // SESSION VALIDATION
  // =====================================

  bool _isCurrentSession(
    int session,
    String? uid,
  ) {
    return !_disposed &&
        session == _session &&
        uid != null &&
        uid == _currentUserId &&
        uid == _auth.currentUser?.uid;
  }

  // =====================================
  // LOAD BILLS FROM FIREBASE
  // =====================================

  void loadBills() {
    if (_disposed) {
      return;
    }

    final version = ++_loadVersion;

    _billSubscription?.cancel();
    _billSubscription = null;

    if (!isLoggedIn) {
      _bills = [];
      _isLoading = false;

      _refresh();
      return;
    }

    final session = _session;
    final uid = _currentUserId;

    _isLoading = true;
    _error = null;

    _refresh();

    if (!_isCurrentSession(session, uid) || version != _loadVersion) {
      return;
    }

    try {
      _billSubscription = _billService.getBills().listen(
        (billList) {
          if (!_isCurrentSession(session, uid) || version != _loadVersion) {
            return;
          }

          _bills = List<BillModel>.from(billList);

          _bills.sort(
            (a, b) => a.dueDate.compareTo(b.dueDate),
          );

          _isLoading = false;

          if (!_isSaving) {
            _error = null;
          }

          _refresh();
        },
        onError: (Object error) {
          if (!_isCurrentSession(session, uid) || version != _loadVersion) {
            return;
          }

          _error = error.toString();
          _isLoading = false;

          _refresh();
        },
      );
    } catch (e) {
      if (!_isCurrentSession(session, uid) || version != _loadVersion) {
        return;
      }

      _error = e.toString();
      _isLoading = false;

      _refresh();
    }
  }

  // Refresh Firebase stream
  void refreshBills() {
    loadBills();
  }

  // =====================================
  // GET BILL BY ID
  // =====================================

  BillModel? getBillById(String billId) {
    for (final bill in _bills) {
      if (bill.id == billId) {
        return bill;
      }
    }

    return null;
  }

  // =====================================
  // NEXT UPCOMING BILL
  // =====================================

  BillModel? get nextUpcomingBill {
    final items = upcomingBills;

    if (items.isEmpty) {
      return null;
    }

    items.sort(
      (a, b) => a.dueDate.compareTo(b.dueDate),
    );

    return items.first;
  }

  // =====================================
  // ADD NEW BILL
  // =====================================

  Future<bool> addBill({
    required String name,
    required String category,
    required double amount,
    required DateTime dueDate,
    String repeat = 'Never',
    String reminder = '3 days before',
    String notes = '',
  }) async {
    if (name.trim().isEmpty) {
      return _setError(
        'Please enter a bill name.',
      );
    }

    if (!amount.isFinite || amount <= 0) {
      return _setError(
        'Please enter a valid bill amount.',
      );
    }

    if (category.trim().isEmpty) {
      return _setError(
        'Please select a category.',
      );
    }

    return _runOperation(() async {
      final now = DateTime.now();

      final bill = BillModel(
        id: _billService.generateBillId(),
        name: name.trim(),
        category: category.trim(),
        amount: amount,
        dueDate: dueDate,
        repeat: repeat,
        reminder: reminder,
        notes: notes.trim(),
        isPaid: false,
        createdAt: now,
        updatedAt: now,
      );

      await _billService.addBill(bill);
    });
  }

  // =====================================
  // UPDATE BILL
  // =====================================

  Future<bool> updateBill(
    BillModel bill,
  ) async {
    if (bill.name.trim().isEmpty) {
      return _setError(
        'Please enter a bill name.',
      );
    }

    if (!bill.amount.isFinite || bill.amount <= 0) {
      return _setError(
        'Please enter a valid bill amount.',
      );
    }

    if (bill.category.trim().isEmpty) {
      return _setError(
        'Please select a category.',
      );
    }

    if (bill.isPaid) {
      return _setError(
        'Mark this bill as unpaid before editing.',
      );
    }

    return _runOperation(
      () async {
        await _billService.updateBill(
          bill.copyWith(
            name: bill.name.trim(),
            notes: bill.notes.trim(),
            updatedAt: DateTime.now(),
          ),
        );
      },
      billId: bill.id,
    );
  }

  // =====================================
  // DELETE BILL
  // =====================================

  Future<bool> deleteBill(
    String billId,
  ) async {
    final bill = getBillById(billId);

    if (bill == null) {
      return _setError('Bill not found.');
    }

    if (bill.isPaid) {
      return _setError(
        'Mark this bill as unpaid before deleting.',
      );
    }

    return _runOperation(
      () async {
        await _billService.deleteBill(billId);
      },
      billId: billId,
    );
  }

  // =====================================
  // MARK AS PAID
  // AUTOMATIC EXPENSE INTEGRATION
  // =====================================

  Future<bool> markAsPaid(
    String billId, {
    String paymentMethod = 'Bank Account',
    String? expenseCategoryId,
    DateTime? paymentDate,
  }) async {
    final bill = getBillById(billId);

    if (bill == null) {
      return _setError('Bill not found.');
    }

    if (bill.isPaid) {
      return _setError(
        'This bill is already paid.',
      );
    }

    if (paymentMethod.trim().isEmpty) {
      return _setError(
        'Please select a payment method.',
      );
    }

    final categoryId = expenseCategoryId?.trim();

    if (categoryId == null || categoryId.isEmpty) {
      return _setError(
        'Please select an expense category.',
      );
    }

    return _runOperation(
      () async {
        await _billService.markAsPaid(
          billId,
          paymentMethod: paymentMethod.trim(),
          expenseCategoryId: categoryId,
          paymentDate: paymentDate ?? DateTime.now(),
        );
      },
      billId: billId,
    );
  }

  // =====================================
  // MARK AS UNPAID
  // REVERSE AUTOMATIC EXPENSE
  // =====================================

  Future<bool> markAsUnpaid(
    String billId,
  ) async {
    final bill = getBillById(billId);

    if (bill == null) {
      return _setError('Bill not found.');
    }

    if (!bill.isPaid) {
      return _setError(
        'This bill is already unpaid.',
      );
    }

    return _runOperation(
      () async {
        await _billService.markAsUnpaid(billId);
      },
      billId: billId,
    );
  }

  // =====================================
  // TOGGLE BILL PAYMENT
  // =====================================

  Future<bool> toggleBillPayment(
    String billId, {
    String paymentMethod = 'Bank Account',
    String? expenseCategoryId,
    DateTime? paymentDate,
  }) async {
    final bill = getBillById(billId);

    if (bill == null) {
      return _setError('Bill not found.');
    }

    if (bill.isPaid) {
      return markAsUnpaid(billId);
    }

    return markAsPaid(
      billId,
      paymentMethod: paymentMethod,
      expenseCategoryId: expenseCategoryId,
      paymentDate: paymentDate,
    );
  }

  // =====================================
  // FILTER BILLS
  // =====================================

  List<BillModel> filterBills(String filter) {
    List<BillModel> result;

    switch (filter.trim().toLowerCase()) {
      case 'paid':
        result = paidBills;
        break;

      case 'unpaid':
        result = unpaidBills;
        break;

      case 'upcoming':
        result = upcomingBills;
        break;

      case 'overdue':
        result = overdueBills;
        break;

      case 'due today':
        result = dueTodayBills;
        break;

      case 'due soon':
        result = dueSoonBills;
        break;

      case 'recurring':
        result = recurringBills;
        break;

      case 'reminders':
        result = reminderBills;
        break;

      default:
        result = List<BillModel>.from(_bills);
    }

    result.sort(
      (a, b) => a.dueDate.compareTo(b.dueDate),
    );

    return result;
  }

  // =====================================
  // SEARCH BILLS
  // =====================================

  List<BillModel> searchBills(
    String query, {
    String filter = 'All',
  }) {
    final search = query.trim().toLowerCase();

    final items = filterBills(filter);

    if (search.isEmpty) {
      return items;
    }

    return items.where((bill) {
      return bill.name.toLowerCase().contains(search) ||
          bill.category.toLowerCase().contains(search) ||
          bill.notes.toLowerCase().contains(search);
    }).toList();
  }

  // =====================================
  // MONTHLY BILLS
  // =====================================

  List<BillModel> getMonthlyBills(
    DateTime month,
  ) {
    return _bills.where((bill) {
      final date = bill.dueDate.toLocal();

      return date.year == month.year && date.month == month.month;
    }).toList();
  }

  double getMonthlyTotal(DateTime month) {
    return _calculateTotal(
      getMonthlyBills(month),
    );
  }

  double getMonthlyPaid(DateTime month) {
    return _calculateTotal(
      getMonthlyBills(month).where((bill) {
        return bill.isPaid;
      }).toList(),
    );
  }

  double getMonthlyUnpaid(DateTime month) {
    return _calculateTotal(
      getMonthlyBills(month).where((bill) {
        return !bill.isPaid;
      }).toList(),
    );
  }

  // =====================================
  // CATEGORY BREAKDOWN
  // =====================================

  Map<String, double> get categoryTotals {
    final result = <String, double>{};

    for (final bill in _bills) {
      result.update(
        bill.category,
        (value) => value + bill.amount,
        ifAbsent: () => bill.amount,
      );
    }

    return result;
  }

  // =====================================
  // DATABASE OPERATION HANDLER
  // =====================================

  Future<bool> _runOperation(
    Future<void> Function() operation, {
    String? billId,
  }) async {
    if (_disposed || _isSaving) {
      return false;
    }

    if (!isLoggedIn) {
      return _setError(
        'Please log in to continue.',
      );
    }

    final session = _session;
    final uid = _currentUserId;

    _isSaving = true;
    _processingBillId = billId;
    _error = null;

    _refresh();

    try {
      if (!_isCurrentSession(session, uid)) {
        return false;
      }

      await operation();

      return _isCurrentSession(session, uid);
    } catch (e) {
      if (_isCurrentSession(session, uid)) {
        _error = e.toString();
      }

      return false;
    } finally {
      if (!_disposed && session == _session) {
        _isSaving = false;
        _processingBillId = null;

        _refresh();
      }
    }
  }

  // =====================================
  // SET ERROR
  // =====================================

  bool _setError(String message) {
    if (!_disposed) {
      _error = message;
      _refresh();
    }

    return false;
  }

  // =====================================
  // CLEAR ERROR
  // =====================================

  void clearError() {
    _error = null;
    _refresh();
  }

  // =====================================
  // SAFE UI REFRESH
  // =====================================

  void _refresh() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  // =====================================
  // DISPOSE
  // =====================================

  @override
  void dispose() {
    _disposed = true;

    _session++;
    _loadVersion++;

    _billSubscription?.cancel();
    _authSubscription?.cancel();

    super.dispose();
  }
}
