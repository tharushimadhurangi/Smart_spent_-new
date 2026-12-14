import 'package:cloud_firestore/cloud_firestore.dart';

// =============================================
// SAVINGS GOAL MODEL
// =============================================

class GoalModel {
  final String id;
  final String name;
  final String category;

  final double targetAmount;
  final double savedAmount;

  final DateTime targetDate;
  final DateTime createdAt;

  final DateTime? updatedAt;
  final DateTime? completedAt;

  final String notes;

  const GoalModel({
    required this.id,
    required this.name,
    required this.category,
    required this.targetAmount,
    required this.savedAmount,
    required this.targetDate,
    required this.createdAt,
    this.updatedAt,
    this.completedAt,
    this.notes = '',
  });

  // =============================================
  // REMAINING AMOUNT
  // =============================================

  double get remainingAmount =>
      (targetAmount - savedAmount).clamp(0.0, double.infinity).toDouble();

  // =============================================
  // PROGRESS
  // =============================================

  double get progress {
    if (targetAmount <= 0) {
      return 0;
    }

    return (savedAmount / targetAmount).clamp(0.0, 1.0).toDouble();
  }

  double get percentage => progress * 100;

  // =============================================
  // COMPLETION STATUS
  // =============================================

  bool get isCompleted => targetAmount > 0 && savedAmount >= targetAmount;

  bool get isActive => !isCompleted && !isOverdue;

  bool get hasSavings => savedAmount > 0;

  // =============================================
  // DATE CALCULATIONS
  // =============================================

  static DateTime _dateOnly(DateTime date) {
    return DateTime.utc(
      date.year,
      date.month,
      date.day,
    );
  }

  int get daysUntilTarget {
    final today = _dateOnly(DateTime.now());
    final target = _dateOnly(targetDate);

    return target.difference(today).inDays;
  }

  int get remainingDays {
    final days = daysUntilTarget;

    return days < 0 ? 0 : days;
  }

  bool get isOverdue => !isCompleted && daysUntilTarget < 0;

  bool get isDueToday => !isCompleted && daysUntilTarget == 0;

  bool get isDueSoon =>
      !isCompleted && daysUntilTarget >= 0 && daysUntilTarget <= 7;

  int get overdueDays => isOverdue ? -daysUntilTarget : 0;

  // =============================================
  // REQUIRED DAILY SAVINGS
  // =============================================

  double get requiredDailySavings {
    if (isCompleted) {
      return 0;
    }

    if (remainingDays <= 0) {
      return remainingAmount;
    }

    return remainingAmount / remainingDays;
  }

  // =============================================
  // REQUIRED WEEKLY SAVINGS
  // =============================================

  double get requiredWeeklySavings {
    if (isCompleted) {
      return 0;
    }

    if (remainingDays <= 7) {
      return remainingAmount;
    }

    return remainingAmount / (remainingDays / 7);
  }

  // =============================================
  // GOAL STATUS
  // =============================================

  String get status {
    if (isCompleted) {
      return 'Completed';
    }

    if (isOverdue) {
      return 'Overdue';
    }

    if (isDueToday) {
      return 'Due Today';
    }

    if (isDueSoon) {
      return 'Due Soon';
    }

    if (savedAmount == 0) {
      return 'Not Started';
    }

    return 'In Progress';
  }

  // =============================================
  // VALIDATION
  // =============================================

  bool get isValid =>
      id.trim().isNotEmpty &&
      name.trim().isNotEmpty &&
      category.trim().isNotEmpty &&
      targetAmount.isFinite &&
      savedAmount.isFinite &&
      targetAmount > 0 &&
      savedAmount >= 0 &&
      savedAmount <= targetAmount;

  // =============================================
  // SAFE DATA CONVERSION
  // =============================================

  static double _parseAmount(dynamic value) {
    double result = 0;

    if (value is num) {
      result = value.toDouble();
    } else if (value is String) {
      result = double.tryParse(
            value.replaceAll(',', '').trim(),
          ) ??
          0;
    }

    if (!result.isFinite || result < 0) {
      return 0;
    }

    return result;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  // =============================================
  // CONVERT TO FIRESTORE MAP
  // =============================================

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'targetAmount': targetAmount,
      'savedAmount': savedAmount,
      'targetDate': Timestamp.fromDate(targetDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
      'completedAt':
          completedAt == null ? null : Timestamp.fromDate(completedAt!),
      'notes': notes,
    };
  }

  // =============================================
  // CREATE MODEL FROM MAP
  // =============================================

  factory GoalModel.fromMap(
    Map<String, dynamic> map,
  ) {
    final createdAt = _parseDate(map['createdAt']) ?? DateTime.now();

    return GoalModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? 'Other',
      targetAmount: _parseAmount(map['targetAmount']),
      savedAmount: _parseAmount(map['savedAmount']),
      targetDate: _parseDate(map['targetDate']) ?? createdAt,
      createdAt: createdAt,
      updatedAt: _parseDate(map['updatedAt']),
      completedAt: _parseDate(map['completedAt']),
      notes: map['notes']?.toString() ?? '',
    );
  }

  // =============================================
  // CREATE MODEL FROM FIRESTORE
  // =============================================

  factory GoalModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return GoalModel.fromMap({
      ...?doc.data(),
      'id': doc.id,
    });
  }

  // =============================================
  // COPY MODEL
  // =============================================

  GoalModel copyWith({
    String? id,
    String? name,
    String? category,
    double? targetAmount,
    double? savedAmount,
    DateTime? targetDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
    String? notes,
    bool clearCompletedAt = false,
  }) {
    return GoalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      targetDate: targetDate ?? this.targetDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
      notes: notes ?? this.notes,
    );
  }
}

// =============================================
// SAVINGS HISTORY MODEL
// =============================================

class SavingsHistoryModel {
  final String id;
  final String goalId;
  final String goalName;

  final double amount;

  final double previousSavedAmount;
  final double newSavedAmount;

  final String paymentMethod;
  final String notes;

  final DateTime date;
  final DateTime createdAt;

  const SavingsHistoryModel({
    required this.id,
    required this.goalId,
    required this.goalName,
    required this.amount,
    required this.previousSavedAmount,
    required this.newSavedAmount,
    required this.date,
    required this.createdAt,
    this.paymentMethod = 'Cash',
    this.notes = '',
  });

  // =============================================
  // VALIDATION
  // =============================================

  bool get isValid =>
      id.trim().isNotEmpty &&
      goalId.trim().isNotEmpty &&
      amount.isFinite &&
      amount > 0 &&
      previousSavedAmount.isFinite &&
      newSavedAmount.isFinite &&
      previousSavedAmount >= 0 &&
      newSavedAmount >= previousSavedAmount &&
      (newSavedAmount - previousSavedAmount - amount).abs() < 0.000001;

  // =============================================
  // CONVERT TO FIRESTORE
  // =============================================

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'goalId': goalId,
      'goalName': goalName,
      'amount': amount,
      'previousSavedAmount': previousSavedAmount,
      'newSavedAmount': newSavedAmount,
      'paymentMethod': paymentMethod,
      'notes': notes,
      'date': Timestamp.fromDate(date),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // =============================================
  // CREATE FROM MAP
  // =============================================

  factory SavingsHistoryModel.fromMap(
    Map<String, dynamic> map,
  ) {
    final createdAt = GoalModel._parseDate(map['createdAt']) ?? DateTime.now();

    return SavingsHistoryModel(
      id: map['id']?.toString() ?? '',
      goalId: map['goalId']?.toString() ?? '',
      goalName: map['goalName']?.toString() ?? '',
      amount: GoalModel._parseAmount(map['amount']),
      previousSavedAmount: GoalModel._parseAmount(
        map['previousSavedAmount'],
      ),
      newSavedAmount: GoalModel._parseAmount(
        map['newSavedAmount'],
      ),
      paymentMethod: map['paymentMethod']?.toString() ?? 'Cash',
      notes: map['notes']?.toString() ?? '',
      date: GoalModel._parseDate(map['date']) ?? createdAt,
      createdAt: createdAt,
    );
  }

  // =============================================
  // CREATE FROM FIRESTORE
  // =============================================

  factory SavingsHistoryModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return SavingsHistoryModel.fromMap({
      ...?doc.data(),
      'id': doc.id,
    });
  }
}
