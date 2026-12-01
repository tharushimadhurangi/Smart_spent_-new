import 'package:cloud_firestore/cloud_firestore.dart';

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
    final data = doc.data()!;

    return ReportTransaction(
      id: doc.id,
      description: data['description'] ?? '',
      type: data['type'] ?? '',
      category: data['category'] ?? 'Other',
      amount: (data['amount'] as num).toDouble(),
      date: (data['date'] as Timestamp).toDate(),
    );
  }

  bool get isIncome => type.toLowerCase() == 'income';

  bool get isExpense => type.toLowerCase() == 'expense';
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
    final data = doc.data()!;

    return ReportBill(
      id: doc.id,
      name: data['name'] ?? '',
      category: data['category'] ?? 'Other',
      amount: (data['amount'] as num).toDouble(),
      dueDate: (data['dueDate'] as Timestamp).toDate(),
      isPaid: data['isPaid'] == true,
      reminderDate: data['reminderDate'] is Timestamp
          ? (data['reminderDate'] as Timestamp).toDate()
          : null,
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

  // Total Income

  double get totalIncome =>
      transactions.where((item) => item.isIncome).fold<double>(
            0.0,
            (total, item) => total + item.amount,
          );

  // Total Expenses

  double get totalExpenses =>
      transactions.where((item) => item.isExpense).fold<double>(
            0.0,
            (total, item) => total + item.amount,
          );

  // Net Cash Flow

  double get balance => totalIncome - totalExpenses;

  // Savings Percentage

  double get savingsRate {
    if (totalIncome <= 0) {
      return 0.0;
    }

    return (balance / totalIncome) * 100;
  }

  // Paid Bills Count

  int get paidBills => bills.where((bill) => bill.isPaid).length;

  // Unpaid Bills Count

  int get unpaidBills => bills.where((bill) => !bill.isPaid).length;

  // Paid Bill Amount

  double get paidBillAmount => bills.where((bill) => bill.isPaid).fold<double>(
        0.0,
        (total, bill) => total + bill.amount,
      );

  // Unpaid Bill Amount

  double get unpaidBillAmount =>
      bills.where((bill) => !bill.isPaid).fold<double>(
            0.0,
            (total, bill) => total + bill.amount,
          );

  // Expense Category Breakdown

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

    return Map<String, double>.fromEntries(entries);
  }

  // Number of Days in Selected Month

  int get daysInMonth => DateTime(month.year, month.month + 1, 0).day;

  // Daily Income and Expenses

  List<double> dailyTotals(String type) {
    final values = List<double>.filled(daysInMonth, 0.0);

    for (final item in transactions) {
      if (item.type.toLowerCase() == type.toLowerCase() &&
          item.date.year == month.year &&
          item.date.month == month.month) {
        values[item.date.day - 1] += item.amount;
      }
    }

    return values;
  }

  // Cumulative Chart Data

  List<double> cumulativeTotals(String type) {
    final daily = dailyTotals(type);

    double runningTotal = 0.0;

    return daily.map((amount) {
      runningTotal += amount;
      return runningTotal;
    }).toList();
  }

  // Financial Health Score

  int? get financialHealthScore {
    if (totalIncome <= 0) {
      return null;
    }

    final savingsScore = (savingsRate / 20).clamp(0.0, 1.0) * 40;

    final expenseRatio = totalExpenses / totalIncome;

    final spendingScore = (1 - expenseRatio).clamp(0.0, 1.0) * 30;

    if (bills.isEmpty) {
      return ((savingsScore + spendingScore) / 70 * 100).clamp(0, 100).round();
    }

    final paymentScore = (paidBills / bills.length) * 30;

    return (savingsScore + spendingScore + paymentScore).clamp(0, 100).round();
  }

  // Financial Health Status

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
