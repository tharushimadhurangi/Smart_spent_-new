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

  int _session = 0;

  StreamSubscription<List<GoalModel>>? _subscription;

  StreamSubscription<User?>? _authSubscription;

  GoalProvider() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) {
      _session++;

      _subscription?.cancel();
      _subscription = null;

      _goals = [];
      _error = null;
      _isSaving = false;
      _isLoading = user != null;

      _safeNotify();

      if (user != null) {
        loadGoals();
      }
    });
  }

  // Getters

  List<GoalModel> get goals => List.unmodifiable(_goals);

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  String? get error => _error;

  List<GoalModel> get activeGoals =>
      _goals.where((g) => !g.isCompleted).toList();

  List<GoalModel> get completedGoals =>
      _goals.where((g) => g.isCompleted).toList();

  int get totalGoals => _goals.length;

  int get activeCount => activeGoals.length;

  int get completedCount => completedGoals.length;

  double get totalSaved => _goals.fold(
        0.0,
        (sum, goal) => sum + goal.savedAmount,
      );

  double get totalTarget => _goals.fold(
        0.0,
        (sum, goal) => sum + goal.targetAmount,
      );

  double get totalRemaining =>
      (totalTarget - totalSaved).clamp(0.0, double.infinity).toDouble();

  double get totalProgress {
    if (totalTarget <= 0) return 0;

    return (totalSaved / totalTarget).clamp(0.0, 1.0).toDouble();
  }

  // Load Goals

  void loadGoals() {
    if (_disposed || FirebaseAuth.instance.currentUser == null) {
      return;
    }

    final session = _session;

    _subscription?.cancel();

    _isLoading = true;
    _error = null;

    _safeNotify();

    _subscription = _service.getGoals().listen(
      (data) {
        if (_disposed || session != _session) return;

        _goals = data;
        _isLoading = false;
        _error = null;

        _safeNotify();
      },
      onError: (Object error) {
        if (_disposed || session != _session) return;

        _error = error.toString();
        _isLoading = false;

        _safeNotify();
      },
    );
  }

  // Create Goal

  Future<bool> addGoal({
    required String name,
    required String category,
    required double targetAmount,
    required DateTime targetDate,
  }) async {
    return _runOperation(() async {
      if (name.trim().isEmpty || !targetAmount.isFinite || targetAmount <= 0) {
        throw ArgumentError('Invalid goal details');
      }

      final goal = GoalModel(
        id: _service.generateGoalId(),
        name: name.trim(),
        category: category,
        targetAmount: targetAmount,
        savedAmount: 0,
        targetDate: targetDate,
        createdAt: DateTime.now(),
      );

      await _service.addGoal(goal);
    });
  }

  // Edit Goal

  Future<bool> updateGoal(GoalModel goal) async {
    return _runOperation(() async {
      await _service.updateGoal(goal);
    });
  }

  // Delete Goal

  Future<bool> deleteGoal(String goalId) async {
    return _runOperation(() async {
      await _service.deleteGoal(goalId);
    });
  }

  // Add Savings

  Future<bool> addSavings(
    String goalId,
    double amount,
  ) async {
    return _runOperation(() async {
      await _service.addSavings(goalId, amount);
    });
  }

  // Filter Goals

  List<GoalModel> filterGoals(String filter) {
    switch (filter) {
      case 'Active':
        return activeGoals;

      case 'Completed':
        return completedGoals;

      default:
        return goals;
    }
  }

  Future<bool> _runOperation(
    Future<void> Function() operation,
  ) async {
    if (_isSaving || _disposed || FirebaseAuth.instance.currentUser == null) {
      return false;
    }

    final session = _session;

    _isSaving = true;
    _error = null;

    _safeNotify();

    try {
      await operation();

      return !_disposed && session == _session;
    } catch (e) {
      if (!_disposed && session == _session) {
        _error = e.toString();
      }

      return false;
    } finally {
      if (!_disposed && session == _session) {
        _isSaving = false;
        _safeNotify();
      }
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;

    _subscription?.cancel();
    _authSubscription?.cancel();

    super.dispose();
  }
}
