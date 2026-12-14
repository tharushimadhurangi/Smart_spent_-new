import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/goal_model.dart';

class GoalService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==========================================
  // CURRENT AUTHENTICATED USER
  // ==========================================

  String get userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not logged in.');
    }

    return user.uid;
  }

  // ==========================================
  // GOALS COLLECTION
  // ==========================================

  CollectionReference<Map<String, dynamic>> get _goalsCollection {
    return _firestore.collection('users').doc(userId).collection('goals');
  }

  // ==========================================
  // VALIDATE DOCUMENT ID
  // ==========================================

  void _validateId(String id) {
    if (id.trim().isEmpty || id.contains('/')) {
      throw ArgumentError('Invalid document ID.');
    }
  }

  // ==========================================
  // GENERATE UNIQUE IDS
  // ==========================================

  String generateGoalId() {
    return _goalsCollection.doc().id;
  }

  String generateSavingsId(String goalId) {
    _validateId(goalId);

    return _goalsCollection.doc(goalId).collection('savings_history').doc().id;
  }

  // ==========================================
  // SAVINGS HISTORY COLLECTION
  // ==========================================

  CollectionReference<Map<String, dynamic>> _historyCollection(String goalId) {
    _validateId(goalId);

    return _goalsCollection.doc(goalId).collection('savings_history');
  }

  // ==========================================
  // ADD GOAL
  // ==========================================

  Future<void> addGoal(GoalModel goal) async {
    _validateId(goal.id);

    if (!goal.isValid) {
      throw ArgumentError('Invalid goal details.');
    }

    final reference = _goalsCollection.doc(goal.id);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (snapshot.exists) {
          throw StateError('Goal already exists.');
        }

        transaction.set(reference, {
          ...goal.toMap(),
          'name': goal.name.trim(),
          'category': goal.category.trim(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'completedAt': goal.isCompleted ? FieldValue.serverTimestamp() : null,
        });
      },
    );
  }

  // ==========================================
  // REAL-TIME GOALS
  // ==========================================

  Stream<List<GoalModel>> getGoals() {
    return _goalsCollection.snapshots().map((snapshot) {
      final goals = snapshot.docs.map(GoalModel.fromFirestore).toList();

      goals.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      return goals;
    });
  }

  // ==========================================
  // GET SINGLE GOAL
  // ==========================================

  Future<GoalModel?> getGoalById(
    String goalId,
  ) async {
    _validateId(goalId);

    final snapshot = await _goalsCollection.doc(goalId).get();

    if (!snapshot.exists) {
      return null;
    }

    return GoalModel.fromFirestore(snapshot);
  }

  // ==========================================
  // WATCH SINGLE GOAL
  // ==========================================

  Stream<GoalModel?> watchGoal(
    String goalId,
  ) {
    _validateId(goalId);

    return _goalsCollection.doc(goalId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return null;
      }

      return GoalModel.fromFirestore(snapshot);
    });
  }

  // ==========================================
  // UPDATE GOAL
  // ==========================================

  Future<void> updateGoal(
    GoalModel goal,
  ) async {
    _validateId(goal.id);

    if (goal.name.trim().isEmpty) {
      throw ArgumentError('Enter a goal name.');
    }

    if (goal.category.trim().isEmpty) {
      throw ArgumentError('Select a category.');
    }

    final reference = _goalsCollection.doc(goal.id);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          throw StateError('Goal not found.');
        }

        final currentGoal = GoalModel.fromFirestore(snapshot);

        final savedAmount = currentGoal.savedAmount;

        if (!goal.targetAmount.isFinite ||
            goal.targetAmount <= 0 ||
            goal.targetAmount < savedAmount) {
          throw ArgumentError(
            'Target amount cannot be less '
            'than the saved amount.',
          );
        }

        final isCompleted = savedAmount >= goal.targetAmount;

        transaction.update(reference, {
          'name': goal.name.trim(),
          'category': goal.category.trim(),
          'targetAmount': goal.targetAmount,
          'targetDate': Timestamp.fromDate(goal.targetDate),
          'notes': goal.notes,
          'updatedAt': FieldValue.serverTimestamp(),
          'completedAt': isCompleted
              ? (snapshot.data()!['completedAt'] ??
                  FieldValue.serverTimestamp())
              : null,
        });
      },
    );
  }

  // ==========================================
  // DELETE GOAL
  // ==========================================

  Future<void> deleteGoal(
    String goalId,
  ) async {
    _validateId(goalId);

    final reference = _goalsCollection.doc(goalId);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          return;
        }

        final goal = GoalModel.fromFirestore(snapshot);

        // Protect existing savings records.
        if (goal.savedAmount > 0) {
          throw StateError(
            'Cannot delete a goal that '
            'contains savings.',
          );
        }

        transaction.delete(reference);
      },
    );
  }

  // ==========================================
  // ADD SAVINGS + SAVE HISTORY
  // ==========================================

  Future<void> addSavings(
    String goalId,
    double amount, {
    String? savingsId,
    String paymentMethod = 'Cash',
    String notes = '',
    DateTime? savingsDate,
  }) async {
    _validateId(goalId);

    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError(
        'Enter a valid savings amount.',
      );
    }

    if (paymentMethod.trim().isEmpty) {
      throw ArgumentError(
        'Select a payment method.',
      );
    }

    // Use the same ID when retrying
    // the same savings request.
    final operationId = savingsId ?? generateSavingsId(goalId);

    _validateId(operationId);

    final reference = _goalsCollection.doc(goalId);

    final historyReference =
        reference.collection('savings_history').doc(operationId);

    final date = savingsDate ?? DateTime.now();

    await _firestore.runTransaction<void>(
      (transaction) async {
        // All reads must happen before writes.
        final goalSnapshot = await transaction.get(reference);

        final historySnapshot = await transaction.get(historyReference);

        if (!goalSnapshot.exists) {
          throw StateError('Goal not found.');
        }

        // Prevent duplicate savings requests.
        if (historySnapshot.exists) {
          final existing = SavingsHistoryModel.fromFirestore(
            historySnapshot,
          );

          if (existing.goalId != goalId ||
              (existing.amount - amount).abs() > 0.000001 ||
              existing.paymentMethod != paymentMethod.trim() ||
              existing.notes != notes.trim()) {
            throw StateError(
              'Savings ID already used for '
              'a different request.',
            );
          }

          return;
        }

        final goal = GoalModel.fromFirestore(goalSnapshot);

        if (!goal.isValid) {
          throw StateError('Invalid goal data.');
        }

        if (goal.isCompleted) {
          throw StateError(
            'This goal is already completed.',
          );
        }

        final remainingAmount = goal.remainingAmount;

        if (amount > remainingAmount + 0.000001) {
          throw StateError(
            'Amount exceeds remaining target.',
          );
        }

        final newSavedAmount = (goal.savedAmount + amount)
            .clamp(0.0, goal.targetAmount)
            .toDouble();

        final actualAmount = newSavedAmount - goal.savedAmount;

        if (actualAmount <= 0) {
          throw StateError(
            'Savings amount is too small.',
          );
        }

        final completed = newSavedAmount >= goal.targetAmount;

        final history = SavingsHistoryModel(
          id: operationId,
          goalId: goalId,
          goalName: goal.name,
          amount: actualAmount,
          previousSavedAmount: goal.savedAmount,
          newSavedAmount: newSavedAmount,
          paymentMethod: paymentMethod.trim(),
          notes: notes.trim(),
          date: date,
          createdAt: DateTime.now(),
        );

        if (!history.isValid) {
          throw StateError(
            'Invalid savings history.',
          );
        }

        // Update the goal.
        transaction.update(reference, {
          'savedAmount': newSavedAmount,
          'updatedAt': FieldValue.serverTimestamp(),
          'completedAt': completed ? FieldValue.serverTimestamp() : null,
        });

        // Save history in the same transaction.
        transaction.set(historyReference, {
          ...history.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }

  // ==========================================
  // REAL-TIME SAVINGS HISTORY
  // ==========================================

  Stream<List<SavingsHistoryModel>> getSavingsHistory(String goalId) {
    return _historyCollection(goalId).snapshots().map((snapshot) {
      final history =
          snapshot.docs.map(SavingsHistoryModel.fromFirestore).toList();

      history.sort(
        (a, b) => b.date.compareTo(a.date),
      );

      return history;
    });
  }

  // ==========================================
  // FETCH SAVINGS HISTORY ONCE
  // ==========================================

  Future<List<SavingsHistoryModel>> fetchSavingsHistory(String goalId) async {
    final snapshot = await _historyCollection(goalId).get();

    final history =
        snapshot.docs.map(SavingsHistoryModel.fromFirestore).toList();

    history.sort(
      (a, b) => b.date.compareTo(a.date),
    );

    return history;
  }

  // ==========================================
  // ACTIVE GOALS
  // ==========================================

  Stream<List<GoalModel>> getActiveGoals() {
    return getGoals().map(
      (goals) => goals.where((goal) => goal.isActive).toList(),
    );
  }

  // ==========================================
  // COMPLETED GOALS
  // ==========================================

  Stream<List<GoalModel>> getCompletedGoals() {
    return getGoals().map(
      (goals) => goals.where((goal) => goal.isCompleted).toList(),
    );
  }

  // ==========================================
  // OVERDUE GOALS
  // ==========================================

  Stream<List<GoalModel>> getOverdueGoals() {
    return getGoals().map(
      (goals) => goals.where((goal) => goal.isOverdue).toList(),
    );
  }

  // ==========================================
  // DUE SOON GOALS
  // ==========================================

  Stream<List<GoalModel>> getDueSoonGoals() {
    return getGoals().map(
      (goals) => goals.where((goal) => goal.isDueSoon).toList(),
    );
  }
}
