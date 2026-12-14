import 'package:intl/intl.dart';

import 'category_model.dart';

class TransactionItem {
  final String id;
  final String userId;
  final String title;
  final String description;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final DateTime date;
  final String paymentMethod;
  final String? notes;
  final DateTime createdAt;

  TransactionItem({
    required this.id,
    this.userId = 'default_user',
    required this.title,
    String? description,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    this.paymentMethod = 'Bank Account',
    this.notes,
    DateTime? createdAt,
  })  : description = description ?? title,
        createdAt = createdAt ?? DateTime.now();

  // ==========================================
  // TRANSACTION TYPE
  // ==========================================

  bool get isIncome => type == TransactionType.income;

  bool get isExpense => type == TransactionType.expense;

  // ==========================================
  // TRANSACTION CATEGORY
  // ==========================================

  TransactionCategory get category =>
      TransactionCategory.getById(categoryId, type);

  // ==========================================
  // CURRENCY FORMAT - ALWAYS TWO DECIMALS
  // ==========================================

  static final NumberFormat _currencyFormatter =
      NumberFormat('#,##0.00', 'en_US');

  static String formatCurrency(
    double val, {
    bool showSign = false,
    bool isIncome = false,
    bool showDecimals = true,
    String currency = 'LKR',
  }) {
    final bool isNegative = val < 0;

    final double absVal = val.abs();

    // Always display two decimal places.
    final String fullNumber = _currencyFormatter.format(absVal);

    // Income and Expense signs
    if (showSign) {
      if (isIncome) {
        return '+ $currency $fullNumber';
      } else {
        return '- $currency $fullNumber';
      }
    }

    // Negative balance
    if (isNegative) {
      return '- $currency $fullNumber';
    }

    return '$currency $fullNumber';
  }

  // ==========================================
  // FORMATTED TRANSACTION AMOUNT
  // ==========================================

  String get formattedAmount {
    return formatCurrency(
      amount,
      showSign: true,
      isIncome: isIncome,
      showDecimals: true,
    );
  }

  // ==========================================
  // FORMATTED DISPLAY AMOUNT
  // ==========================================

  String get formattedDisplayAmount {
    return formatCurrency(
      amount,
      showSign: false,
      showDecimals: true,
    );
  }

  // ==========================================
  // FORMATTED DATE
  // ==========================================

  String get formattedDate {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final monthStr = months[date.month - 1];

    final dayStr = date.day.toString().padLeft(2, '0');

    return '$monthStr $dayStr, ${date.year}';
  }

  // ==========================================
  // FORMATTED TIME
  // ==========================================

  String get formattedTime {
    final hour = date.hour;

    final minute = date.minute.toString().padLeft(2, '0');

    final period = hour >= 12 ? 'PM' : 'AM';

    final standardHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);

    return '${standardHour.toString().padLeft(2, '0')}:'
        '$minute $period';
  }

  // ==========================================
  // DATE AND TRANSACTION TYPE
  // ==========================================

  String get fullDateSubtitle {
    return '$formattedDate • '
        '${isIncome ? "Income" : "Expense"}';
  }

  // ==========================================
  // COPY TRANSACTION
  // ==========================================

  TransactionItem copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    double? amount,
    TransactionType? type,
    String? categoryId,
    DateTime? date,
    String? paymentMethod,
    String? notes,
    DateTime? createdAt,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,

      // Preserve decimal amount
      amount: amount ?? this.amount,

      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ==========================================
  // CONVERT TRANSACTION TO JSON
  // ==========================================

  Map<String, dynamic> toJson() {
    return {
      'id': id,

      'userId': userId,

      'title': title,

      'description': description,

      // Store amount as double
      'amount': amount.toDouble(),

      'type': type == TransactionType.income ? 'income' : 'expense',

      'categoryId': categoryId,

      'date': date.toIso8601String(),

      'paymentMethod': paymentMethod,

      'notes': notes,

      'createdAt': createdAt.toIso8601String(),
    };
  }

  // ==========================================
  // LOAD TRANSACTION FROM JSON
  // ==========================================

  factory TransactionItem.fromJson(
    Map<String, dynamic> json,
  ) {
    final desc =
        (json['description'] as String?) ?? (json['title'] as String?) ?? '';

    return TransactionItem(
      id: json['id'] as String,

      userId: (json['userId'] as String?) ?? 'default_user',

      title: (json['title'] as String?) ?? desc,

      description: desc,

      // Convert numeric values to double
      amount: (json['amount'] as num).toDouble(),

      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,

      categoryId: json['categoryId'] as String,

      date: DateTime.parse(
        json['date'] as String,
      ),

      paymentMethod: (json['paymentMethod'] as String?) ?? 'Bank Account',

      notes: json['notes'] as String?,

      createdAt: json['createdAt'] != null
          ? DateTime.parse(
              json['createdAt'] as String,
            )
          : DateTime.now(),
    );
  }
}
