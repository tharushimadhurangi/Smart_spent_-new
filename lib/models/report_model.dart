import 'package:cloud_firestore/cloud_firestore.dart';

// ==========================================
// DATE CONVERSION HELPER
// ==========================================

DateTime parseReportDate(dynamic value) {
  if (value is Timestamp) {
    return value.toDate();
  }

  if (value is DateTime) {
    return value;
  }

  if (value is String) {
    final parsed = DateTime.tryParse(value.trim());

    if (parsed != null) {
      return parsed;
    }
  }

  throw FormatException(
    'Invalid report date: $value',
  );
}

// ==========================================
// OPTIONAL DATE CONVERSION
// ==========================================

DateTime? parseOptionalReportDate(dynamic value) {
  if (value == null) {
    return null;
  }

  if (value is String && value.trim().isEmpty) {
    return null;
  }

  return parseReportDate(value);
}

// ==========================================
// AMOUNT CONVERSION - DOUBLE
// ==========================================

double parseReportAmount(dynamic value) {
  double? amount;

  if (value is num) {
    amount = value.toDouble();
  } else if (value is String) {
    amount = double.tryParse(
      value.trim().replaceAll(',', ''),
    );
  }

  if (amount == null || !amount.isFinite) {
    throw FormatException(
      'Invalid report amount: $value',
    );
  }

  return amount;
}

// ==========================================
// REPORT TRANSACTION MODEL
// ==========================================

class ReportTransaction {
  final String id;
  final String description;
  final String type;
  final String category;
  final double amount;
  final DateTime date;

  const ReportTransaction({
    required this.id,
    required this.description,
    required this.type,
    required this.category,
    required this.amount,
    required this.date,
  });

  factory ReportTransaction.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError(
        'Transaction not found: ${doc.id}',
      );
    }

    return ReportTransaction(
      id: doc.id,

      description: (data['description'] ?? data['title'] ?? '').toString(),

      type: (data['type'] ?? '').toString().trim().toLowerCase(),

      category: (data['category'] ?? data['categoryId'] ?? 'Other').toString(),

      // Supports int, double and numeric String
      amount: parseReportAmount(
        data['amount'],
      ),

      // Supports Timestamp, String and DateTime
      date: parseReportDate(
        data['date'],
      ),
    );
  }

  bool get isIncome => type.trim().toLowerCase() == 'income';

  bool get isExpense => type.trim().toLowerCase() == 'expense';
}

// ==========================================
// REPORT BILL MODEL
// ==========================================

class ReportBill {
  final String id;
  final String name;
  final String category;
  final double amount;
  final DateTime dueDate;
  final bool isPaid;
  final DateTime? reminderDate;

  const ReportBill({
    required this.id,
    required this.name,
    required this.category,
    required this.amount,
    required this.dueDate,
    required this.isPaid,
    this.reminderDate,
  });

  factory ReportBill.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError(
        'Bill not found: ${doc.id}',
      );
    }

    return ReportBill(
      id: doc.id,

      name: (data['name'] ?? '').toString(),

      category: (data['category'] ?? 'Other').toString(),

      // Always use double
      amount: parseReportAmount(
        data['amount'],
      ),

      // FIXED: Supports String and Timestamp
      dueDate: parseReportDate(
        data['dueDate'],
      ),

      // Supports existing and legacy bill data
      isPaid: (data['isPaid'] ?? data['paid']) == true,

      // Supports nullable reminder dates
      reminderDate: parseOptionalReportDate(
        data['reminderDate'],
      ),
    );
  }
}

// ==========================================
// MAIN REPORT DATA MODEL
// ==========================================

class ReportData {
  final DateTime month;

  final List<ReportTransaction> transactions;

  final List<ReportBill> bills;

  final List<ReportBill> upcomingReminders;

  const ReportData({
    required this.month,
    required this.transactions,
    required this.bills,
    required this.upcomingReminders,
  });

  // ==========================================
  // TOTAL INCOME
  // ==========================================

  double get totalIncome {
    return transactions.where((item) => item.isIncome).fold<double>(
          0.0,
          (total, item) => total + item.amount,
        );
  }

  // ==========================================
  // TOTAL EXPENSES
  // ==========================================

  double get totalExpenses {
    return transactions.where((item) => item.isExpense).fold<double>(
          0.0,
          (total, item) => total + item.amount,
        );
  }

  // ==========================================
  // NET CASH FLOW
  // ==========================================

  double get balance {
    return totalIncome - totalExpenses;
  }

  // ==========================================
  // SAVINGS PERCENTAGE
  // ==========================================

  double get savingsRate {
    if (totalIncome <= 0) {
      return 0.0;
    }

    return (balance / totalIncome) * 100.0;
  }

  // ==========================================
  // PAID BILLS COUNT
  // ==========================================

  int get paidBills {
    return bills.where((bill) => bill.isPaid).length;
  }

  // ==========================================
  // UNPAID BILLS COUNT
  // ==========================================

  int get unpaidBills {
    return bills.where((bill) => !bill.isPaid).length;
  }

  // ==========================================
  // PAID BILL AMOUNT
  // ==========================================

  double get paidBillAmount {
    return bills.where((bill) => bill.isPaid).fold<double>(
          0.0,
          (total, bill) => total + bill.amount,
        );
  }

  // ==========================================
  // UNPAID BILL AMOUNT
  // ==========================================

  double get unpaidBillAmount {
    return bills.where((bill) => !bill.isPaid).fold<double>(
          0.0,
          (total, bill) => total + bill.amount,
        );
  }

  // ==========================================
  // EXPENSE CATEGORY BREAKDOWN
  // ==========================================

  Map<String, double> get categoryTotals {
    final Map<String, double> totals = {};

    for (final item in transactions) {
      if (!item.isExpense) {
        continue;
      }

      totals[item.category] = (totals[item.category] ?? 0.0) + item.amount;
    }

    final entries = totals.entries.toList()
      ..sort(
        (a, b) => b.value.compareTo(a.value),
      );

    return Map<String, double>.fromEntries(
      entries,
    );
  }

  // ==========================================
  // NUMBER OF DAYS IN SELECTED MONTH
  // ==========================================

  int get daysInMonth {
    return DateTime(
      month.year,
      month.month + 1,
      0,
    ).day;
  }

  // ==========================================
  // DAILY INCOME AND EXPENSES
  // ==========================================

  List<double> dailyTotals(String type) {
    final List<double> values = List<double>.filled(
      daysInMonth,
      0.0,
    );

    final selectedType = type.trim().toLowerCase();

    for (final item in transactions) {
      final transactionType = item.type.trim().toLowerCase();

      if (transactionType == selectedType &&
          item.date.year == month.year &&
          item.date.month == month.month) {
        values[item.date.day - 1] += item.amount;
      }
    }

    return values;
  }

  // ==========================================
  // CUMULATIVE CHART DATA
  // ==========================================

  List<double> cumulativeTotals(String type) {
    final daily = dailyTotals(type);

    double runningTotal = 0.0;

    return daily.map((amount) {
      runningTotal += amount;

      return runningTotal;
    }).toList();
  }

  // ==========================================
  // FINANCIAL HEALTH SCORE
  // ==========================================

  int? get financialHealthScore {
    if (totalIncome <= 0) {
      return null;
    }

    final double savingsScore =
        (savingsRate / 20.0).clamp(0.0, 1.0).toDouble() * 40.0;

    final double expenseRatio = totalExpenses / totalIncome;

    final double spendingScore =
        (1.0 - expenseRatio).clamp(0.0, 1.0).toDouble() * 30.0;

    if (bills.isEmpty) {
      return ((savingsScore + spendingScore) / 70.0 * 100.0)
          .clamp(0.0, 100.0)
          .round();
    }

    final double paymentScore = (paidBills / bills.length) * 30.0;

    return (savingsScore + spendingScore + paymentScore)
        .clamp(0.0, 100.0)
        .round();
  }

  // ==========================================
  // FINANCIAL HEALTH STATUS
  // ==========================================

  String get healthStatus {
    final score = financialHealthScore;

    if (score == null) {
      return 'Not enough data';
    }

    if (score >= 80) {
      return 'Excellent';
    }

    if (score >= 60) {
      return 'Good';
    }

    if (score >= 40) {
      return 'Fair';
    }

    return 'Needs improvement';
  }
}
