import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/goal_model.dart';
import '../services/goal_service.dart';

class GoalProvider extends ChangeNotifier {
  final GoalService _service = GoalService();

  List<GoalModel> _goals = [];

  bool _isLoading = false;
  bool _isSaving = false;
  bool _disposed = false;

  String? _error;
  final Map<String, String> _pendingSavingsIds = {};

  List<GoalModel> get overdueGoals =>
      _goals.where((goal) => goal.isOverdue).toList();
  List<GoalModel> get dueSoonGoals =>
      _goals.where((goal) => goal.isDueSoon).toList();
  int get overdueCount => overdueGoals.length;
  int get dueSoonCount => dueSoonGoals.length;

  String generateSavingsId(String goalId) => _service.generateSavingsId(goalId);

  Stream<List<SavingsHistoryModel>> getSavingsHistory(String goalId) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (_disposed || uid == null) {
      return Stream.error(StateError('Please log in first.'));
    }
    return _service.getSavingsHistory(goalId).takeWhile(
        (_) => !_disposed && FirebaseAuth.instance.currentUser?.uid == uid);
  }

  Future<List<SavingsHistoryModel>> fetchSavingsHistory(String goalId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (_disposed || uid == null) {
      throw StateError('Please log in first.');
    }
    final history = await _service.fetchSavingsHistory(goalId);
    if (_disposed || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('User session changed.');
    }
    return history;
  }

  int _session = 0;
  int _loadVersion = 0;

  StreamSubscription<List<GoalModel>>? _subscription;
  StreamSubscription<User?>? _authSubscription;

  // =====================================
  // INITIALIZATION
  // =====================================

  GoalProvider() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (_disposed) return;

      _session++;
      _loadVersion++;

      _subscription?.cancel();
      _subscription = null;

      _goals = [];
      _pendingSavingsIds.clear();
      _error = null;
      _isSaving = false;
      _isLoading = user != null;

      _safeNotify();

      if (user != null) {
        loadGoals();
      }
    });
  }

  // =====================================
  // GETTERS
  // =====================================

  List<GoalModel> get goals => List.unmodifiable(_goals);

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  String? get error => _error;

  // =====================================
  // ACTIVE AND COMPLETED GOALS
  // =====================================

  List<GoalModel> get activeGoals {
    return _goals.where((goal) => !goal.isCompleted).toList();
  }

  List<GoalModel> get completedGoals {
    return _goals.where((goal) => goal.isCompleted).toList();
  }

  // =====================================
  // GOAL COUNTS
  // =====================================

  int get totalGoals => _goals.length;

  int get activeCount => activeGoals.length;

  int get completedCount => completedGoals.length;

  // =====================================
  // SAVINGS CALCULATIONS
  // =====================================

  double get totalSaved {
    return _goals.fold<double>(
      0.0,
      (total, goal) => total + goal.savedAmount,
    );
  }

  double get totalTarget {
    return _goals.fold<double>(
      0.0,
      (total, goal) => total + goal.targetAmount,
    );
  }

  double get totalRemaining {
    return (totalTarget - totalSaved).clamp(0.0, double.infinity).toDouble();
  }

  double get totalProgress {
    if (totalTarget <= 0) return 0.0;

    return (totalSaved / totalTarget).clamp(0.0, 1.0).toDouble();
  }

  double get progressPercentage {
    return totalProgress * 100;
  }

  // =====================================
  // LOAD GOALS FROM FIREBASE
  // =====================================

  void loadGoals() {
    if (_disposed) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _loadVersion++;

      _subscription?.cancel();
      _subscription = null;

      _goals = [];
      _isLoading = false;
      _error = 'Please log in to view goals.';

      _safeNotify();
      return;
    }

    final session = _session;
    final version = ++_loadVersion;
    final userId = user.uid;

    _subscription?.cancel();
    _subscription = null;

    _isLoading = true;
    _error = null;

    _safeNotify();

    bool isCurrent() {
      return !_disposed &&
          session == _session &&
          version == _loadVersion &&
          FirebaseAuth.instance.currentUser?.uid == userId;
    }

    try {
      _subscription = _service.getGoals().listen(
        (data) {
          if (!isCurrent()) return;

          _goals = data;
          _isLoading = false;
          _error = null;

          debugPrint(
            'Firebase goals loaded: ${data.length}',
          );

          _safeNotify();
        },
        onError: (Object error) {
          if (!isCurrent()) return;

          _error = error.toString();
          _isLoading = false;

          debugPrint(
            'Firebase goals error: $error',
          );

          _safeNotify();
        },
      );
    } catch (e) {
      if (!isCurrent()) return;

      _error = e.toString();
      _isLoading = false;

      _safeNotify();
    }
  }

  // =====================================
  // REFRESH GOALS
  // =====================================

  void refreshGoals() {
    loadGoals();
  }

  // =====================================
  // CREATE GOAL
  // =====================================

  Future<bool> addGoal({
    required String name,
    required String category,
    required double targetAmount,
    required DateTime targetDate,
    String notes = '',
  }) async {
    return _runOperation(() async {
      if (name.trim().isEmpty) {
        throw ArgumentError(
          'Please enter a goal name.',
        );
      }

      if (category.trim().isEmpty) {
        throw ArgumentError(
          'Please select a category.',
        );
      }

      if (!targetAmount.isFinite || targetAmount <= 0) {
        throw ArgumentError(
          'Please enter a valid target amount.',
        );
      }

      final goal = GoalModel(
        id: _service.generateGoalId(),
        name: name.trim(),
        category: category.trim(),
        targetAmount: targetAmount,
        savedAmount: 0.0,
        targetDate: targetDate,
        createdAt: DateTime.now(),
        notes: notes.trim(),
      );

      await _service.addGoal(goal);

      debugPrint('Goal saved to Firebase.');
    });
  }

  // =====================================
  // UPDATE GOAL
  // =====================================

  Future<bool> updateGoal(GoalModel goal) async {
    return _runOperation(() async {
      if (goal.name.trim().isEmpty) {
        throw ArgumentError(
          'Please enter a goal name.',
        );
      }

      if (!goal.targetAmount.isFinite || goal.targetAmount <= 0) {
        throw ArgumentError(
          'Invalid target amount.',
        );
      }

      if (goal.targetAmount < goal.savedAmount) {
        throw ArgumentError(
          'Target cannot be less than saved amount.',
        );
      }

      await _service.updateGoal(goal);

      debugPrint('Goal updated successfully.');
    });
  }

  // =====================================
  // DELETE GOAL
  // =====================================

  Future<bool> deleteGoal(String goalId) async {
    return _runOperation(() async {
      if (goalId.trim().isEmpty) {
        throw ArgumentError('Invalid goal ID.');
      }

      await _service.deleteGoal(goalId);

      debugPrint('Goal deleted successfully.');
    });
  }

  // =====================================
  // ADD SAVINGS
  // =====================================

  Future<bool> addSavings(
    String goalId,
    double amount, {
    String? savingsId,
    String paymentMethod = 'Cash',
    String notes = '',
    DateTime? savingsDate,
  }) async {
    return _runOperation(() async {
      if (goalId.trim().isEmpty || goalId.contains('/')) {
        throw ArgumentError('Invalid goal ID.');
      }
      if (!amount.isFinite || amount <= 0) {
        throw ArgumentError('Please enter a valid savings amount.');
      }
      if (paymentMethod.trim().isEmpty) {
        throw ArgumentError('Select a payment method.');
      }
      final session = _session;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final key = [
        goalId,
        amount,
        paymentMethod.trim(),
        notes.trim(),
        savingsDate?.toIso8601String()
      ].toString();
      final operationId = savingsId ??
          _pendingSavingsIds.putIfAbsent(
            key,
            () => _service.generateSavingsId(goalId),
          );
      // The service validates the latest balance inside its transaction.
      // Do not reject retries based on potentially stale provider data.
      await _service.addSavings(
        goalId,
        amount,
        savingsId: operationId,
        paymentMethod: paymentMethod.trim(),
        notes: notes.trim(),
        savingsDate: savingsDate,
      );
      if (!_disposed &&
          session == _session &&
          FirebaseAuth.instance.currentUser?.uid == uid) {
        _pendingSavingsIds.remove(key);
      }
    });
  }

  // =====================================
  // FIND GOAL BY ID
  // =====================================

  GoalModel? getGoalById(String goalId) {
    for (final goal in _goals) {
      if (goal.id == goalId) {
        return goal;
      }
    }

    return null;
  }

  // =====================================
  // FILTER GOALS
  // =====================================

  List<GoalModel> filterGoals(String filter) {
    switch (filter.trim().toLowerCase()) {
      case 'active':
        return activeGoals;

      case 'completed':
        return completedGoals;
      case 'overdue':
        return overdueGoals;
      case 'due soon':
        return dueSoonGoals;

      default:
        return goals;
    }
  }

  // =====================================
  // SEARCH GOALS
  // =====================================

  List<GoalModel> searchGoals(String query) {
    final search = query.trim().toLowerCase();

    return _goals.where((goal) {
      return goal.name.toLowerCase().contains(search) ||
          goal.category.toLowerCase().contains(search);
    }).toList();
  }

  // =====================================
  // DATABASE OPERATION HANDLER
  // =====================================

  Future<bool> _runOperation(
    Future<void> Function() operation,
  ) async {
    if (_disposed || _isSaving) {
      return false;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _error = 'Please log in first.';

      _safeNotify();
      return false;
    }

    final session = _session;
    final userId = user.uid;

    _isSaving = true;
    _error = null;

    _safeNotify();

    bool isCurrent() {
      return !_disposed &&
          session == _session &&
          FirebaseAuth.instance.currentUser?.uid == userId;
    }

    try {
      if (!isCurrent()) return false;
      await operation();

      return isCurrent();
    } catch (e) {
      if (isCurrent()) {
        _error = e.toString();

        debugPrint(
          'Goal operation failed: $e',
        );
      }

      return false;
    } finally {
      if (isCurrent()) {
        _isSaving = false;

        _safeNotify();
      }
    }
  }

  // =====================================
  // CLEAR ERROR
  // =====================================

  void clearError() {
    _error = null;

    _safeNotify();
  }

  // =====================================
  // SAFE UI UPDATE
  // =====================================

  void _safeNotify() {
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
    _pendingSavingsIds.clear();

    _session++;
    _loadVersion++;

    _subscription?.cancel();
    _authSubscription?.cancel();

    super.dispose();
  }
}
