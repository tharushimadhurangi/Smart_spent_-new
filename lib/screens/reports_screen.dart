import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../home_page.dart';
import '../models/report_model.dart';
import '../services/report_service.dart';
import '../services/report_export_service.dart';

import '../widget/reports/cash_flow_chart.dart';
import '../widget/reports/category_chart.dart';
import '../widget/reports/financial_health_card.dart';
import '../widget/reports/report_summary_card.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportService _reportService = ReportService();

  final ReportExportService _exportService = ReportExportService();

  final NumberFormat money = NumberFormat('#,##0.00', 'en_US');

  static const primary = Color(0xFFB9F568);
  static const darkBackground = Color(0xFF111713);
  static const darkCard = Color(0xFF202923);
  static const expenseColor = Color(0xFFF87171);

  DateTime selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  late Stream<ReportData> reportStream;

  bool isExporting = false;

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get cardColor => isDark ? darkCard : Colors.white;

  Color get greenColor => isDark ? primary : const Color(0xFF31551C);

  Color get textColor => isDark ? Colors.white : darkBackground;

  @override
  void initState() {
    super.initState();

    reportStream = _reportService.watchReport(selectedMonth);
  }

  void goToDashboard() {
    if (!mounted || isExporting) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomePage()),
      (route) => false,
    );
  }

  // Change selected month

  void changeMonth(int direction) {
    if (isExporting) return;
    final nextMonth = DateTime(
      selectedMonth.year,
      selectedMonth.month + direction,
    );

    final now = DateTime.now();

    final currentMonth = DateTime(
      now.year,
      now.month,
    );

    if (nextMonth.isAfter(currentMonth)) return;

    setState(() {
      selectedMonth = nextMonth;

      reportStream = _reportService.watchReport(selectedMonth);
    });
  }

  // Refresh report

  Future<void> refreshReport() async {
    setState(() {
      reportStream = _reportService.watchReport(selectedMonth);
    });
  }

  // Main UI

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: isDark ? darkBackground : const Color(0xFFF5F7F2),
      appBar: AppBar(
        title: const Text('Financial Reports'),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: isExporting ? null : goToDashboard),
        actions: [
          IconButton(
              icon: const Icon(Icons.home_outlined),
              tooltip: 'Dashboard',
              onPressed: isExporting ? null : goToDashboard)
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<ReportData>(
          stream: reportStream,
          builder: (context, snapshot) {
            final report = snapshot.data;

            final isReady =
                snapshot.connectionState != ConnectionState.waiting &&
                    !snapshot.hasError &&
                    report != null;

            return RefreshIndicator(
              color: greenColor,
              onRefresh: refreshReport,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  30,
                ),
                children: [
                  buildHeader(isReady ? report : null),
                  const SizedBox(height: 24),
                  buildMonthSelector(),
                  const SizedBox(height: 22),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    buildLoading()
                  else if (snapshot.hasError)
                    buildError(
                      snapshot.error.toString(),
                    )
                  else if (report == null)
                    buildEmpty()
                  else ...[
                    buildBalanceCard(report),
                    const SizedBox(height: 16),
                    buildSummaryCards(report),
                    const SizedBox(height: 20),
                    CategoryChart(categoryTotals: buildCategoryTotals(report)),
                    const SizedBox(height: 20),
                    buildIncomeSavingsChart(report),
                    const SizedBox(height: 20),
                    FinancialHealthCard(report: report),
                    const SizedBox(height: 20),
                    buildBillOverview(report),
                    const SizedBox(height: 20),
                    buildReminders(report),
                    const SizedBox(height: 20),
                    buildRecentTransactions(report),
                    const SizedBox(height: 20),
                    buildExportSection(report),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: isExporting ? null : goToDashboard,
                      icon: const Icon(Icons.home_outlined),
                      label: const Text('Back to Dashboard'),
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF24492F),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(18)),
                    ),
                    const SizedBox(height: 30),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // Header

  Widget buildHeader(ReportData? report) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Analytics',
                style: TextStyle(
                  color: textColor,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Understand your money better.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: greenColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: IconButton(
            onPressed: report == null || isExporting
                ? null
                : () => showExportOptions(report),
            icon: Icon(
              Icons.file_download_outlined,
              color: greenColor,
            ),
          ),
        ),
      ],
    );
  }

  // Month Selector

  Widget buildMonthSelector() {
    final now = DateTime.now();

    final isCurrentMonth =
        selectedMonth.year == now.year && selectedMonth.month == now.month;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => changeMonth(-1),
            icon: const Icon(
              Icons.chevron_left_rounded,
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  color: greenColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    DateFormat('MMMM yyyy').format(selectedMonth),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: isCurrentMonth ? null : () => changeMonth(1),
            icon: const Icon(
              Icons.chevron_right_rounded,
            ),
          ),
        ],
      ),
    );
  }

  // Main Balance Card

  Widget buildBalanceCard(ReportData report) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFD4FFA0),
            Color(0xFFA3E85B),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: darkBackground,
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                'Net cash flow',
                style: TextStyle(
                  color: darkBackground,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'LKR ${money.format(report.balance)}',
              style: const TextStyle(
                color: darkBackground,
                fontSize: 36,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  report.balance >= 0 ? Icons.trending_up : Icons.trending_down,
                  color: darkBackground,
                  size: 18,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    report.totalIncome > 0
                        ? '${report.savingsRate.toStringAsFixed(1)}% savings rate'
                        : 'Savings rate unavailable',
                    style: const TextStyle(
                      color: darkBackground,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Income and Expense Cards

  Widget buildSummaryCards(ReportData report) {
    return Row(
      children: [
        Expanded(
          child: ReportSummaryCard(
            title: 'Total income',
            amount: report.totalIncome,
            icon: Icons.south_west_rounded,
            color: greenColor,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ReportSummaryCard(
            title: 'Total expenses',
            amount: report.totalExpenses,
            icon: Icons.north_east_rounded,
            color: expenseColor,
          ),
        ),
      ],
    );
  }

  // Reusable Section Card

  Widget sectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }

  // Bill Payment Overview

  Widget buildBillOverview(ReportData report) {
    final totalBills = report.bills.length;

    final progress = totalBills == 0 ? 0.0 : report.paidBills / totalBills;

    return sectionCard(
      title: 'Bill payment overview',
      subtitle: 'Track your monthly bill payments',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: billMetric(
                  'Paid bills',
                  report.paidBills,
                  report.paidBillAmount,
                  greenColor,
                  Icons.check_circle_outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: billMetric(
                  'Unpaid bills',
                  report.unpaidBills,
                  report.unpaidBillAmount,
                  Colors.orange,
                  Icons.pending_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              color: greenColor,
              backgroundColor: Colors.grey.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            totalBills == 0
                ? 'No bills this month'
                : '${(progress * 100).toStringAsFixed(0)}% of bills completed',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget billMetric(
    String title,
    int count,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 25,
          ),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'LKR ${money.format(amount)}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Upcoming Reminders

  Widget buildReminders(ReportData report) {
    return sectionCard(
      title: 'Upcoming reminders',
      subtitle: 'Payments due in the next 30 days',
      child: report.upcomingReminders.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(15),
                child: Column(
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 40,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'No upcoming reminders',
                      style: TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: report.upcomingReminders.map((bill) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      color: Colors.orange,
                    ),
                  ),
                  title: Text(
                    bill.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Reminder: ${DateFormat('dd MMM yyyy').format(
                      bill.reminderDate ?? bill.dueDate,
                    )}',
                    style: const TextStyle(
                      fontSize: 12,
                    ),
                  ),
                  trailing: Text(
                    'LKR ${money.format(bill.amount)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }

  // Recent Transactions

  Widget buildRecentTransactions(ReportData report) {
    return sectionCard(
      title: 'Monthly activity',
      subtitle: 'Recent income and expense records',
      child: report.transactions.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(15),
              child: Center(
                child: Text(
                  'No transactions this month',
                  style: TextStyle(
                    color: Colors.grey,
                  ),
                ),
              ),
            )
          : Column(
              children: report.transactions.take(10).map((item) {
                final color = item.isIncome ? greenColor : expenseColor;

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      item.isIncome
                          ? Icons.south_west_rounded
                          : Icons.north_east_rounded,
                      color: color,
                    ),
                  ),
                  title: Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${item.category} Ã¢â‚¬Â¢ ${DateFormat('dd MMM').format(item.date)}',
                    style: const TextStyle(
                      fontSize: 12,
                    ),
                  ),
                  trailing: Text(
                    '${item.isIncome ? '+' : '-'} LKR ${money.format(item.amount)}',
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }

  // Export Section

  Widget buildExportSection(ReportData report) {
    return sectionCard(
      title: 'Download reports',
      subtitle: 'Export your monthly financial records',
      child: isExporting
          ? LinearProgressIndicator(color: greenColor)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: () => exportReport(report, 'pdf'),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Generate PDF'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF477A3C),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(18),
                  ),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: exportButton('Print', Icons.print_outlined,
                          () => exportReport(report, 'preview'))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: exportButton('Share', Icons.share_outlined,
                          () => exportReport(report, 'share'))),
                ]),
                const SizedBox(height: 12),
                exportButton('Export CSV', Icons.table_chart_outlined,
                    () => exportReport(report, 'csv')),
              ],
            ),
    );
  }

  Widget exportButton(
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return OutlinedButton.icon(
      onPressed: isExporting ? null : onTap,
      icon: Icon(
        icon,
        size: 18,
      ),
      label: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: greenColor,
        padding: const EdgeInsets.symmetric(
          vertical: 18,
          horizontal: 8,
        ),
        side: BorderSide(
          color: greenColor,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  // Export Function

  Future<void> exportReport(
    ReportData report,
    String format,
  ) async {
    if (isExporting) return;

    setState(() {
      isExporting = true;
    });

    try {
      if (format == 'csv') {
        await _exportService.exportCsv(report);
      } else if (format == 'preview') {
        await _exportService.previewPdf(report);
      } else if (format == 'share') {
        await _exportService.shareReport(report);
      } else if (format == 'pdf') {
        await _exportService.exportPdf(report);
      } else {
        throw ArgumentError('Unsupported export format: $format');
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Export failed: $error',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isExporting = false;
        });
      }
    }
  }

  // Export Bottom Sheet

  void showExportOptions(ReportData report) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Export report',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('MMMM yyyy').format(report.month),
                  style: const TextStyle(
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Icon(
                    Icons.table_chart_outlined,
                    color: greenColor,
                  ),
                  title: const Text('Export CSV'),
                  subtitle: const Text(
                    'Excel and Google Sheets',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    exportReport(report, 'csv');
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.picture_as_pdf_outlined,
                    color: greenColor,
                  ),
                  title: const Text('Export PDF'),
                  subtitle: const Text(
                    'Download complete financial report',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    exportReport(report, 'pdf');
                  },
                ),
                ListTile(
                  leading: Icon(Icons.share_outlined, color: greenColor),
                  title: const Text('Share PDF'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    exportReport(report, 'share');
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.print_outlined,
                    color: greenColor,
                  ),
                  title: const Text('Print / Preview'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    exportReport(report, 'preview');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Loading UI

  Widget buildLoading() {
    return Padding(
      padding: const EdgeInsets.all(50),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(
              color: greenColor,
            ),
            const SizedBox(height: 18),
            const Text(
              'Loading your reports...',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  // Empty UI

  Widget buildEmpty() {
    return const Padding(
      padding: EdgeInsets.all(30),
      child: Column(
        children: [
          Icon(
            Icons.analytics_outlined,
            size: 60,
            color: Colors.grey,
          ),
          SizedBox(height: 15),
          Text(
            'No reports available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Add income and expense records to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  // Error UI

  Widget buildError(String error) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 50,
          ),
          const SizedBox(height: 16),
          const Text(
            'Unable to load reports',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            error,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: refreshReport,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Map<String, double> buildCategoryTotals(ReportData report) {
    final Map<String, double> totals = {};

    for (final item in report.transactions) {
      if (item.isIncome) continue;

      if (!item.amount.isFinite || item.amount <= 0) {
        continue;
      }

      final category =
          item.category.trim().isEmpty ? 'Other' : item.category.trim();

      totals.update(
        category,
        (value) => value + item.amount,
        ifAbsent: () => item.amount,
      );
    }

    return totals;
  }

  Widget buildIncomeSavingsChart(ReportData report) {
    final month = report.month;
    final now = DateTime.now();

    final daysInMonth = DateTime(
      month.year,
      month.month + 1,
      0,
    ).day;

    final isCurrentMonth = month.year == now.year && month.month == now.month;

    final days = isCurrentMonth ? now.day : daysInMonth;

    final dailyIncome = List<double>.filled(days, 0.0);
    final dailyExpenses = List<double>.filled(days, 0.0);

    for (final item in report.transactions) {
      final date = item.date;

      if (date.year != month.year || date.month != month.month) {
        continue;
      }

      if (!item.amount.isFinite || item.amount <= 0) {
        continue;
      }

      final index = date.day - 1;

      if (index < 0 || index >= days) {
        continue;
      }

      if (item.isIncome) {
        dailyIncome[index] += item.amount;
      } else {
        dailyExpenses[index] += item.amount;
      }
    }

    final labels = List<String>.generate(
      days,
      (index) => '${index + 1}',
    );

    final savingsValues = List<double>.generate(
      days,
      (index) => dailyIncome[index] - dailyExpenses[index],
    );

    return CashFlowChart(
      labels: labels,
      incomeValues: dailyIncome,
      savingsValues: savingsValues,
    );
  }
}
