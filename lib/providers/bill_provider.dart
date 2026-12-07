import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/bill_model.dart';
import '../services/bill_service.dart';

class BillProvider extends ChangeNotifier {
  final BillService _billService = BillService();

  List<BillModel> _bills = [];

  bool _isLoading = false;
  bool _isSaving = false;
  bool _disposed = false;

  String? _error;

  StreamSubscription<List<BillModel>>? _billSubscription;
  StreamSubscription<User?>? _authSubscription;

  int _session = 0;

  // =====================================
  // INITIALIZATION
  // =====================================

  BillProvider() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (_disposed) return;

      _session++;

      _billSubscription?.cancel();
      _billSubscription = null;

      _bills = [];
      _error = null;
      _isLoading = false;
      _isSaving = false;

      if (user != null) {
        loadBills();
      } else {
        _refresh();
      }
    });
  }

  // =====================================
  // GETTERS
  // =====================================

  List<BillModel> get bills => List.unmodifiable(_bills);

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  String? get error => _error;

  // =====================================
  // FILTERED BILLS
  // =====================================

  List<BillModel> get paidBills {
    return _bills.where((bill) => bill.isPaid).toList();
  }

  List<BillModel> get unpaidBills {
    return _bills.where((bill) => !bill.isPaid).toList();
  }

  List<BillModel> get upcomingBills {
    return _bills
        .where(
          (bill) => !bill.isPaid && !bill.isOverdue,
        )
        .toList();
  }

  List<BillModel> get overdueBills {
    return _bills
        .where(
          (bill) => !bill.isPaid && bill.isOverdue,
        )
        .toList();
  }

  // =====================================
  // TOTAL AMOUNTS
  // =====================================

  double get totalBills {
    return _bills.fold<double>(
      0.0,
      (total, bill) => total + bill.amount,
    );
  }

  double get totalPaid {
    return paidBills.fold<double>(
      0.0,
      (total, bill) => total + bill.amount,
    );
  }

  double get totalUnpaid {
    return unpaidBills.fold<double>(
      0.0,
      (total, bill) => total + bill.amount,
    );
  }

  double get totalOverdue {
    return overdueBills.fold<double>(
      0.0,
      (total, bill) => total + bill.amount,
    );
  }

  double get paidPercentage {
    if (totalBills <= 0) return 0.0;

    return (totalPaid / totalBills).clamp(0.0, 1.0).toDouble();
  }

  // =====================================
  // BILL COUNTS
  // =====================================

  int get totalBillCount => _bills.length;

  int get paidCount => paidBills.length;

  int get unpaidCount => unpaidBills.length;

  int get upcomingCount => upcomingBills.length;

  int get overdueCount => overdueBills.length;

  // =====================================
  // LOAD BILLS FROM FIREBASE
  // =====================================

  void loadBills() {
    if (_disposed) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _bills = [];
      _isLoading = false;
      _error = 'Please log in to view bills.';

      _refresh();
      return;
    }

    _billSubscription?.cancel();

    final session = _session;

    _isLoading = true;
    _error = null;

    _refresh();

    try {
      _billSubscription = _billService.getBills().listen(
        (billList) {
          if (_disposed || session != _session) {
            return;
          }

          _bills = billList;

          _isLoading = false;
          _error = null;

          _refresh();
        },
        onError: (Object error) {
          if (_disposed || session != _session) {
            return;
          }

          _error = error.toString();
          _isLoading = false;

          debugPrint(
            'Firebase bills error: $error',
          );

          _refresh();
        },
      );
    } catch (e) {
      _error = e.toString();
      _isLoading = false;

      _refresh();
    }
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
    if (name.trim().isEmpty || !amount.isFinite || amount <= 0) {
      _error = 'Enter a valid bill name and amount.';

      _refresh();
      return false;
    }

    return _runOperation(() async {
      final bill = BillModel(
        id: _billService.generateBillId(),
        name: name.trim(),
        category: category,
        amount: amount,
        dueDate: dueDate,
        repeat: repeat,
        reminder: reminder,
        notes: notes.trim(),
        isPaid: false,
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
    if (bill.name.trim().isEmpty || !bill.amount.isFinite || bill.amount <= 0) {
      _error = 'Enter a valid bill name and amount.';

      _refresh();
      return false;
    }

    return _runOperation(() async {
      await _billService.updateBill(bill);
    });
  }

  // =====================================
  // DELETE BILL
  // =====================================

  Future<bool> deleteBill(
    String billId,
  ) async {
    if (billId.trim().isEmpty) {
      return false;
    }

    return _runOperation(() async {
      await _billService.deleteBill(billId);
    });
  }

  // =====================================
  // MARK AS PAID
  // =====================================

  Future<bool> markAsPaid(
    String billId,
  ) async {
    final bill = getBillById(billId);

    if (bill == null) {
      _error = 'Bill not found.';
      _refresh();
      return false;
    }

    if (bill.isPaid) {
      return true;
    }

    return _runOperation(() async {
      await _billService.markAsPaid(billId);
    });
  }

  // =====================================
  // MARK AS UNPAID
  // =====================================

  Future<bool> markAsUnpaid(
    String billId,
  ) async {
    final bill = getBillById(billId);

    if (bill == null) {
      _error = 'Bill not found.';
      _refresh();
      return false;
    }

    if (!bill.isPaid) {
      return true;
    }

    return _runOperation(() async {
      await _billService.markAsUnpaid(billId);
    });
  }

  // =====================================
  // FIND BILL BY ID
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

  List<BillModel> searchBills(String query) {
    final search = query.trim().toLowerCase();

    return _bills.where((bill) {
      return bill.name.toLowerCase().contains(search) ||
          bill.category.toLowerCase().contains(search);
    }).toList();
  }

  // =====================================
  // DATABASE OPERATION HANDLER
  // =====================================

  Future<bool> _runOperation(
    Future<void> Function() operation,
  ) async {
    if (_isSaving || _disposed) {
      return false;
    }

    if (FirebaseAuth.instance.currentUser == null) {
      _error = 'Please log in first.';

      _refresh();
      return false;
    }

    final session = _session;

    _isSaving = true;
    _error = null;

    _refresh();

    try {
      await operation();

      return !_disposed && session == _session;
    } catch (e) {
      if (!_disposed && session == _session) {
        _error = e.toString();

        debugPrint(
          'Bill operation failed: $e',
        );
      }

      return false;
    } finally {
      if (!_disposed && session == _session) {
        _isSaving = false;

        _refresh();
      }
    }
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

    _billSubscription?.cancel();
    _authSubscription?.cancel();

    super.dispose();
  }
}
