import 'package:cloud_firestore/cloud_firestore.dart';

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

  // Payment integration
  final String? paymentMethod;
  final String? expenseTransactionId;

  // Record timestamps
  final DateTime? createdAt;
  final DateTime? updatedAt;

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
    this.paymentMethod,
    this.expenseTransactionId,
    this.createdAt,
    this.updatedAt,
  });

  // Convert Firebase dates safely
  static DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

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

  // Convert amount safely
  static double _parseAmount(dynamic value) {
    final double result;

    if (value is num) {
      result = value.toDouble();
    } else {
      result = double.tryParse(
            value.toString(),
          ) ??
          0.0;
    }

    return result.isFinite && result >= 0 ? result : 0.0;
  }

  // Date without time
  static DateTime _dateOnly(DateTime date) {
    final local = date.toLocal();

    return DateTime(
      local.year,
      local.month,
      local.day,
    );
  }

  // Calendar date for day difference
  static DateTime _calendarDate(DateTime date) {
    final local = date.toLocal();

    return DateTime.utc(
      local.year,
      local.month,
      local.day,
    );
  }

  // Check overdue status
  bool get isOverdue {
    final today = _dateOnly(DateTime.now());
    final due = _dateOnly(dueDate);

    return !isPaid && due.isBefore(today);
  }

  // Check whether bill is due today
  bool get isDueToday {
    return !isPaid && _dateOnly(dueDate) == _dateOnly(DateTime.now());
  }

  // Number of days until due date
  int get daysUntilDue {
    return _calendarDate(dueDate)
        .difference(
          _calendarDate(DateTime.now()),
        )
        .inDays;
  }

  // Check upcoming bills
  bool get isUpcoming {
    return !isPaid && daysUntilDue >= 0;
  }

  // Check bills due within seven days
  bool get isDueSoon {
    return !isPaid && daysUntilDue >= 0 && daysUntilDue <= 7;
  }

  // Check whether bill has an expense
  bool get hasLinkedExpense {
    return expenseTransactionId != null &&
        expenseTransactionId!.trim().isNotEmpty;
  }

  // Calculate reminder date
  DateTime? get reminderDate {
    final value = reminder.trim().toLowerCase();
    final due = _dateOnly(dueDate);

    if (value == 'never' || value == 'none' || value == 'no reminder') {
      return null;
    }

    if (value == 'on due date') {
      return due;
    }

    final match = RegExp(
      r'^(\d+)\s+days?\s+before$',
    ).firstMatch(value);

    if (match != null) {
      final days = int.tryParse(
        match.group(1) ?? '',
      );

      if (days != null) {
        return DateTime(
          due.year,
          due.month,
          due.day - days,
        );
      }
    }

    return null;
  }

  // Check whether reminder is due
  bool get shouldRemind {
    final date = reminderDate;

    if (isPaid || date == null) {
      return false;
    }

    final today = _dateOnly(DateTime.now());

    return !today.isBefore(_dateOnly(date));
  }

  // Check recurring bill
  bool get isRecurring {
    final value = repeat.trim().toLowerCase();

    return value.isNotEmpty && value != 'never' && value != 'none';
  }

  // Bill status
  String get status {
    if (isPaid) {
      return 'Paid';
    }

    if (isOverdue) {
      return 'Overdue';
    }

    return 'Upcoming';
  }

  // Detailed status for UI
  String get detailedStatus {
    if (isPaid) {
      return 'Paid';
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

    return 'Upcoming';
  }

  // Convert bill to Firebase data
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'amount': amount,

      // Keep compatibility with existing bills
      'dueDate': dueDate.toIso8601String(),

      'repeat': repeat,
      'reminder': reminder,
      'reminderDate': reminderDate?.toIso8601String(),

      'notes': notes,
      'isPaid': isPaid,
      'paidDate': paidDate?.toIso8601String(),

      'paymentMethod': paymentMethod,
      'expenseTransactionId': expenseTransactionId,

      'createdAt': createdAt?.toIso8601String(),

      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  // Read Firebase data
  factory BillModel.fromMap(
    Map<String, dynamic> map,
  ) {
    final dueDate = _parseDate(map['dueDate']);

    if (dueDate == null) {
      throw const FormatException(
        'Invalid bill due date',
      );
    }

    final isPaid =
        map['isPaid'] == true || (map['isPaid'] == null && map['paid'] == true);

    return BillModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Unnamed Bill',
      category: map['category']?.toString() ?? 'Other',
      amount: _parseAmount(map['amount']),
      dueDate: dueDate,
      repeat: map['repeat']?.toString() ?? 'Never',
      reminder: map['reminder']?.toString() ?? '3 days before',
      notes: map['notes']?.toString() ?? '',
      isPaid: isPaid,
      paidDate: isPaid ? _parseDate(map['paidDate']) : null,
      paymentMethod: isPaid ? map['paymentMethod']?.toString() : null,
      expenseTransactionId:
          isPaid ? map['expenseTransactionId']?.toString() : null,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
    );
  }

  // Read directly from Firestore document
  factory BillModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError(
        'Bill document does not exist',
      );
    }

    return BillModel.fromMap({
      ...data,
      'id': doc.id,
    });
  }

  // Update existing bill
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
    String? paymentMethod,
    String? expenseTransactionId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final paid = isPaid ?? this.isPaid;

    return BillModel(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      repeat: repeat ?? this.repeat,
      reminder: reminder ?? this.reminder,
      notes: notes ?? this.notes,
      isPaid: paid,
      paidDate: paid ? paidDate ?? this.paidDate : null,
      paymentMethod: paid ? paymentMethod ?? this.paymentMethod : null,
      expenseTransactionId:
          paid ? expenseTransactionId ?? this.expenseTransactionId : null,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
