import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/goal_model.dart';

class GoalService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Current authenticated user

  String get userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not logged in.');
    }

    return user.uid;
  }

  // Firebase collection

  CollectionReference<Map<String, dynamic>> get _goalsCollection {
    return _firestore.collection('users').doc(userId).collection('goals');
  }

  // Generate unique goal ID

  String generateGoalId() {
    return _goalsCollection.doc().id;
  }

  // =====================================
  // ADD GOAL
  // =====================================

  Future<void> addGoal(GoalModel goal) async {
    if (goal.name.trim().isEmpty) {
      throw ArgumentError('Enter a goal name.');
    }

    if (!goal.targetAmount.isFinite || goal.targetAmount <= 0) {
      throw ArgumentError('Invalid target amount.');
    }

    await _goalsCollection.doc(goal.id).set({
      ...goal.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // =====================================
  // REAL-TIME GOALS
  // =====================================

  Stream<List<GoalModel>> getGoals() {
    return _goalsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return GoalModel.fromMap({
          ...doc.data(),
          'id': doc.id,
        });
      }).toList();
    });
  }

  // =====================================
  // UPDATE GOAL
  // =====================================

  Future<void> updateGoal(GoalModel goal) async {
    if (goal.name.trim().isEmpty) {
      throw ArgumentError('Enter a goal name.');
    }

    final reference = _goalsCollection.doc(goal.id);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          throw StateError('Goal not found.');
        }

        final data = snapshot.data()!;

        final savedAmount = (data['savedAmount'] as num? ?? 0).toDouble();

        if (!goal.targetAmount.isFinite ||
            goal.targetAmount <= 0 ||
            goal.targetAmount < savedAmount) {
          throw ArgumentError(
            'Invalid target amount.',
          );
        }

        transaction.update(reference, {
          'name': goal.name.trim(),
          'category': goal.category,
          'targetAmount': goal.targetAmount,
          'targetDate': Timestamp.fromDate(goal.targetDate),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }

  // =====================================
  // DELETE GOAL
  // =====================================

  Future<void> deleteGoal(String goalId) async {
    if (goalId.trim().isEmpty) {
      throw ArgumentError('Invalid goal ID.');
    }

    await _goalsCollection.doc(goalId).delete();
  }

  // =====================================
  // ADD SAVINGS
  // =====================================

  Future<void> addSavings(
    String goalId,
    double amount,
  ) async {
    if (!amount.isFinite || amount <= 0) {
      throw ArgumentError(
        'Enter a valid savings amount.',
      );
    }

    final reference = _goalsCollection.doc(goalId);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          throw StateError('Goal not found.');
        }

        final data = snapshot.data()!;

        final savedAmount = (data['savedAmount'] as num? ?? 0).toDouble();

        final targetAmount = (data['targetAmount'] as num? ?? 0).toDouble();

        final remainingAmount = targetAmount - savedAmount;

        if (amount > remainingAmount) {
          throw StateError(
            'Amount exceeds remaining target.',
          );
        }

        final newAmount = savedAmount + amount;

        transaction.update(reference, {
          'savedAmount': newAmount,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }
}
