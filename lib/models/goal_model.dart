import 'package:cloud_firestore/cloud_firestore.dart';

class GoalModel {
  final String id;
  final String name;
  final String category;
  final double targetAmount;
  final double savedAmount;
  final DateTime targetDate;
  final DateTime createdAt;

  const GoalModel({
    required this.id,
    required this.name,
    required this.category,
    required this.targetAmount,
    required this.savedAmount,
    required this.targetDate,
    required this.createdAt,
  });

  double get remainingAmount =>
      (targetAmount - savedAmount).clamp(0.0, double.infinity).toDouble();

  double get progress {
    if (targetAmount <= 0) return 0;

    return (savedAmount / targetAmount).clamp(0.0, 1.0).toDouble();
  }

  double get percentage => progress * 100;

  bool get isCompleted => targetAmount > 0 && savedAmount >= targetAmount;

  int get remainingDays {
    final days = targetDate.difference(DateTime.now()).inDays;

    return days < 0 ? 0 : days;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'targetAmount': targetAmount,
      'savedAmount': savedAmount,
      'targetDate': Timestamp.fromDate(targetDate),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory GoalModel.fromMap(
    Map<String, dynamic> map,
  ) {
    return GoalModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      category: map['category'] ?? 'Other',
      targetAmount: (map['targetAmount'] as num? ?? 0).toDouble(),
      savedAmount: (map['savedAmount'] as num? ?? 0).toDouble(),
      targetDate: (map['targetDate'] as Timestamp).toDate(),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }

  GoalModel copyWith({
    String? id,
    String? name,
    String? category,
    double? targetAmount,
    double? savedAmount,
    DateTime? targetDate,
    DateTime? createdAt,
  }) {
    return GoalModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      targetDate: targetDate ?? this.targetDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
