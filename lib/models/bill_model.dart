class BillModel {
  final String id;
  final String name;
  final String category;
  final double amount;
  final DateTime dueDate;
  final String repeat;
  final String reminder;
  final String notes;
  final bool isPaid;
  final DateTime? paidDate;

  const BillModel({
    required this.id,
    required this.name,
    required this.category,
    required this.amount,
    required this.dueDate,
    this.repeat = 'Never',
    this.reminder = '3 days before',
    this.notes = '',
    this.isPaid = false,
    this.paidDate,
  });

  // Check overdue status
  bool get isOverdue {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final due = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day,
    );

    return !isPaid && due.isBefore(today);
  }

  // Bill status
  String get status {
    if (isPaid) return 'Paid';
    if (isOverdue) return 'Overdue';

    return 'Upcoming';
  }

  // Convert to Firebase data
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'amount': amount,
      'dueDate': dueDate.toIso8601String(),
      'repeat': repeat,
      'reminder': reminder,
      'notes': notes,
      'isPaid': isPaid,
      'paidDate': paidDate?.toIso8601String(),
    };
  }

  // Read Firebase data
  factory BillModel.fromMap(
    Map<String, dynamic> map,
  ) {
    return BillModel(
      id: map['id'] as String,
      name: map['name'] as String,
      category: map['category'] as String,
      amount: (map['amount'] as num).toDouble(),
      dueDate: DateTime.parse(
        map['dueDate'] as String,
      ),
      repeat: map['repeat'] as String? ?? 'Never',
      reminder: map['reminder'] as String? ?? '3 days before',
      notes: map['notes'] as String? ?? '',
      isPaid: map['isPaid'] as bool? ?? false,
      paidDate: map['paidDate'] == null
          ? null
          : DateTime.parse(
              map['paidDate'] as String,
            ),
    );
  }

  // Update bill
  BillModel copyWith({
    String? id,
    String? name,
    String? category,
    double? amount,
    DateTime? dueDate,
    String? repeat,
    String? reminder,
    String? notes,
    bool? isPaid,
    DateTime? paidDate,
  }) {
    return BillModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      repeat: repeat ?? this.repeat,
      reminder: reminder ?? this.reminder,
      notes: notes ?? this.notes,
      isPaid: isPaid ?? this.isPaid,
      paidDate: (isPaid ?? this.isPaid) ? paidDate ?? this.paidDate : null,
    );
  }
}
