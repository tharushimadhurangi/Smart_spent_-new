import 'package:cloud_firestore/cloud_firestore.dart';

// ==========================================
// FIREBASE DATA CONVERTER
// ==========================================

class ReportConverter {
  static DateTime? parseDate(dynamic value) {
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

  static DateTime requiredDate(dynamic value) {
    final date = parseDate(value);

    if (date == null) {
      throw const FormatException('Invalid report date');
    }

    return date;
  }

  static double parseAmount(dynamic value) {
    final amount =
        value is num ? value.toDouble() : double.tryParse(value.toString());

    if (amount == null || !amount.isFinite) {
      throw const FormatException('Invalid report amount');
    }

    return amount;
  }

  static String parseText(
    dynamic value, {
    String fallback = '',
  }) {
    final text = value?.toString().trim() ?? '';

    return text.isEmpty ? fallback : text;
  }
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
      throw StateError('Transaction not found');
    }

    return ReportTransaction(
      id: doc.id,
      description: ReportConverter.parseText(
        data['description'],
        fallback: ReportConverter.parseText(
          data['title'],
          fallback: 'Transaction',
        ),
      ),
      type: ReportConverter.parseText(
        data['type'],
      ).toLowerCase(),
      category: ReportConverter.parseText(
        data['category'],
        fallback: ReportConverter.parseText(
          data['categoryId'],
          fallback: 'Other',
        ),
      ),
      amount: ReportConverter.parseAmount(
        data['amount'],
      ),
      date: ReportConverter.requiredDate(
        data['date'],
      ),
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
  final DateTime? paidDate;
  bool get isOverdue {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    return !isPaid && dueDate.isBefore(today);
  }

  const ReportBill({
    required this.id,
    required this.name,
    required this.category,
    required this.amount,
    required this.dueDate,
    required this.isPaid,
    this.reminderDate,
    this.paidDate,
  });

  factory ReportBill.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) {
      throw StateError('Bill not found');
    }

    final dueDate = ReportConverter.requiredDate(
      data['dueDate'],
    );

    DateTime? reminderDate = ReportConverter.parseDate(
      data['reminderDate'],
    );

    final reminder = ReportConverter.parseText(
      data['reminder'],
    ).toLowerCase();

    // Convert reminder settings into a date

    if (reminderDate == null) {
      switch (reminder) {
        case 'on due date':
          reminderDate = dueDate;
          break;

        case '1 day before':
          reminderDate = dueDate.subtract(
            const Duration(days: 1),
          );
          break;

        case '3 days before':
          reminderDate = dueDate.subtract(
            const Duration(days: 3),
          );
          break;

        case '7 days before':
          reminderDate = dueDate.subtract(
            const Duration(days: 7),
          );
          break;
      }
    }

    return ReportBill(
      id: doc.id,
      name: ReportConverter.parseText(
        data['name'],
        fallback: 'Bill',
      ),
      category: ReportConverter.parseText(
        data['category'],
        fallback: 'Other',
      ),
      amount: ReportConverter.parseAmount(
        data['amount'],
      ),
      dueDate: dueDate,
      isPaid: data['isPaid'] == true,
      reminderDate: reminderDate,
      paidDate: ReportConverter.parseDate(
        data['paidDate'],
      ),
    );
  }

  bool get isOverdue {
    if (isPaid) return false;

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

    return due.isBefore(today);
  }

  String get status {
    if (isPaid) return 'Paid';

    if (isOverdue) return 'Overdue';

    return 'Upcoming';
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
  // TRANSACTION FILTERS
  // ==========================================

  List<ReportTransaction> get incomeTransactions {
    return transactions.where((item) => item.isIncome).toList();
  }

  List<ReportTransaction> get expenseTransactions {
    return transactions.where((item) => item.isExpense).toList();
  }

  int get transactionCount => transactions.length;

  int get incomeCount => incomeTransactions.length;

  int get expenseCount => expenseTransactions.length;

  // ==========================================
  // TOTAL INCOME
  // ==========================================

  double get totalIncome {
    return incomeTransactions.fold<double>(
      0.0,
      (total, item) => total + item.amount,
    );
  }

  // ==========================================
  // TOTAL EXPENSES
  // ==========================================

  double get totalExpenses {
    return expenseTransactions.fold<double>(
      0.0,
      (total, item) => total + item.amount,
    );
  }

  // ==========================================
  // NET CASH FLOW
  // ==========================================

  double get balance => totalIncome - totalExpenses;

  double get netSavings => balance;

  bool get hasPositiveBalance => balance > 0;

  bool get hasTransactions => transactions.isNotEmpty;

  // ==========================================
  // SAVINGS RATE
  // ==========================================

  double get savingsRate {
    if (totalIncome <= 0) {
      return 0.0;
    }

    return (balance / totalIncome) * 100;
  }

  double get expenseRatio {
    if (totalIncome <= 0) {
      return 0.0;
    }

    return (totalExpenses / totalIncome) * 100;
  }

  // ==========================================
  // LINEAR PROGRESS BAR DATA
  // ==========================================

  double get incomeProgress {
    final total = totalIncome + totalExpenses;

    if (total <= 0) return 0.0;

    return (totalIncome / total).clamp(0.0, 1.0).toDouble();
  }

  double get expenseProgress {
    final total = totalIncome + totalExpenses;

    if (total <= 0) return 0.0;

    return (totalExpenses / total).clamp(0.0, 1.0).toDouble();
  }

  double get savingsProgress {
    if (totalIncome <= 0) return 0.0;

    return (balance / totalIncome).clamp(0.0, 1.0).toDouble();
  }

  // ==========================================
  // BILL REPORTS
  // ==========================================

  int get totalBills => bills.length;

  int get paidBills => bills.where((bill) => bill.isPaid).length;

  int get unpaidBills => bills.where((bill) => !bill.isPaid).length;

  int get overdueBills => bills.where((bill) => bill.isOverdue).length;

  int get upcomingBills => bills
      .where(
        (bill) => !bill.isPaid && !bill.isOverdue,
      )
      .length;

  double get totalBillAmount {
    return bills.fold<double>(
      0.0,
      (total, bill) => total + bill.amount,
    );
  }

  double get paidBillAmount {
    return bills.where((bill) => bill.isPaid).fold<double>(
          0.0,
          (total, bill) => total + bill.amount,
        );
  }

  double get unpaidBillAmount {
    return bills.where((bill) => !bill.isPaid).fold<double>(
          0.0,
          (total, bill) => total + bill.amount,
        );
  }

  double get overdueBillAmount {
    return bills.where((bill) => bill.isOverdue).fold<double>(
          0.0,
          (total, bill) => total + bill.amount,
        );
  }

  double get billPaymentProgress {
    if (totalBillAmount <= 0) {
      return 0.0;
    }

    return (paidBillAmount / totalBillAmount).clamp(0.0, 1.0).toDouble();
  }

  // ==========================================
  // EXPENSE CATEGORY BREAKDOWN
  // ==========================================

  Map<String, double> get categoryTotals {
    final Map<String, double> totals = {};

    for (final item in expenseTransactions) {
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
  // INCOME CATEGORY BREAKDOWN
  // ==========================================

  Map<String, double> get incomeCategoryTotals {
    final Map<String, double> totals = {};

    for (final item in incomeTransactions) {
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
  // CATEGORY PERCENTAGES
  // ==========================================

  Map<String, double> get categoryPercentages {
    if (totalExpenses <= 0) {
      return {};
    }

    return categoryTotals.map(
      (category, amount) => MapEntry(
        category,
        (amount / totalExpenses) * 100,
      ),
    );
  }

  String get highestExpenseCategory {
    if (categoryTotals.isEmpty) {
      return 'No expenses';
    }

    return categoryTotals.entries.first.key;
  }

  // ==========================================
  // DAYS IN SELECTED MONTH
  // ==========================================

  int get daysInMonth {
    return DateTime(
      month.year,
      month.month + 1,
      0,
    ).day;
  }

  // ==========================================
  // DAILY CHART DATA
  // ==========================================

  List<double> dailyTotals(String type) {
    final values = List<double>.filled(
      daysInMonth,
      0.0,
    );

    final selectedType = type.toLowerCase();

    for (final item in transactions) {
      if (item.type.toLowerCase() != selectedType) {
        continue;
      }

      if (item.date.year != month.year || item.date.month != month.month) {
        continue;
      }

      values[item.date.day - 1] += item.amount;
    }

    return values;
  }

  List<double> get dailyIncome => dailyTotals('income');

  List<double> get dailyExpenses => dailyTotals('expense');

  // ==========================================
  // DAILY NET CASH FLOW
  // ==========================================

  List<double> get dailySavings {
    final income = dailyIncome;
    final expenses = dailyExpenses;

    return List<double>.generate(
      daysInMonth,
      (index) => income[index] - expenses[index],
    );
  }

  // ==========================================
  // WEEKLY CHART DATA
  // ==========================================

  int get weeksInMonth => (daysInMonth / 7).ceil();

  List<double> weeklyTotals(String type) {
    final daily = dailyTotals(type);

    final values = List<double>.filled(
      weeksInMonth,
      0.0,
    );

    for (int i = 0; i < daily.length; i++) {
      final weekIndex = i ~/ 7;

      values[weekIndex] += daily[i];
    }

    return values;
  }

  List<double> get weeklyIncome => weeklyTotals('income');

  List<double> get weeklyExpenses => weeklyTotals('expense');

  List<double> get weeklySavings {
    final income = weeklyIncome;
    final expenses = weeklyExpenses;

    return List<double>.generate(
      weeksInMonth,
      (index) => income[index] - expenses[index],
    );
  }

  // ==========================================
  // CUMULATIVE LINE CHART DATA
  // ==========================================

  List<double> cumulativeTotals(String type) {
    final daily = dailyTotals(type);

    double runningTotal = 0.0;

    return daily.map((amount) {
      runningTotal += amount;

      return runningTotal;
    }).toList();
  }

  List<double> get cumulativeIncome => cumulativeTotals('income');

  List<double> get cumulativeExpenses => cumulativeTotals('expense');

  List<double> get cumulativeSavings {
    final income = cumulativeIncome;
    final expenses = cumulativeExpenses;

    return List<double>.generate(
      daysInMonth,
      (index) => income[index] - expenses[index],
    );
  }

  // ==========================================
  // AVERAGE DAILY EXPENSES
  // ==========================================

  double get averageDailyExpenses {
    return totalExpenses / daysInMonth;
  }

  double get averageDailyIncome {
    return totalIncome / daysInMonth;
  }

  // ==========================================
  // HIGHEST DAILY EXPENSE
  // ==========================================

  double get highestDailyExpense {
    double highest = 0.0;

    for (final amount in dailyExpenses) {
      if (amount > highest) {
        highest = amount;
      }
    }

    return highest;
  }

  // ==========================================
  // FINANCIAL HEALTH SCORE
  // ==========================================

  int? get financialHealthScore {
    if (totalIncome <= 0) {
      return null;
    }

    final savingsScore = (savingsRate / 20).clamp(0.0, 1.0) * 40;

    final ratio = totalExpenses / totalIncome;

    final spendingScore = (1 - ratio).clamp(0.0, 1.0) * 30;

    if (bills.isEmpty) {
      return ((savingsScore + spendingScore) / 70 * 100).clamp(0, 100).round();
    }

    final paymentScore = (paidBills / bills.length) * 30;

    return (savingsScore + spendingScore + paymentScore).clamp(0, 100).round();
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
