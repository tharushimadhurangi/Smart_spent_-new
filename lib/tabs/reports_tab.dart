import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:file_saver/file_saver.dart';
import 'package:share_plus/share_plus.dart';
import '../providers/goal_provider.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/report_model.dart';
import '../services/report_service.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  TimePeriodFilter selectedPeriod = TimePeriodFilter.allTime;

  int selectedBar = -1;
  final GlobalKey _reportKey = GlobalKey();
  bool _exporting = false;
  bool _billsReady = false;
  ReportData? _latestBillReport;

  final ReportService _reportService = ReportService();
  late final Stream<User?> _authStream;
  Stream<ReportData>? _reportStream;
  String? _reportUid;
  DateTime? _reportMonth;

  @override
  void initState() {
    super.initState();
    _authStream = FirebaseAuth.instance.authStateChanges();
  }

  static const green = Color(0xFF65AD42);
  static const darkGreen = Color(0xFF24492F);
  static const lightGreen = Color(0xFFCDE8BD);
  static const secondaryGreen = Color(0xFF477A3C);
  static const red = Color(0xFFEF6464);

  final money = NumberFormat('#,##0.00');

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get backgroundColor =>
      isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF);

  Color get cardColor => isDark ? const Color(0xFF202C24) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  Color get mutedColor =>
      isDark ? const Color(0xFFA5B4A7) : const Color(0xFF84927F);

  Color get expenseColor => isDark ? lightGreen : darkGreen;

  String formatMoney(double amount) {
    return 'Rs. ${money.format(amount)}';
  }

  // =====================================
  // MAIN REPORTS PAGE
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(
              color: green,
            ),
          );
        }

        final allTransactions = [
          ...provider.incomeTransactions,
          ...provider.expenseTransactions,
        ];

        final items = provider.filterByPeriod(
          allTransactions,
          selectedPeriod,
        );

        final income = _total(items, true);
        final expenses = _total(items, false);
        final savings = income - expenses;

        return Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            title: const Text('Reports'),
            actions: [
              if (_exporting)
                const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2)))
              else
                PopupMenuButton<String>(
                  tooltip: 'Export report',
                  icon: const Icon(Icons.download_rounded),
                  onSelected: (value) => _export(value, items),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'pdf', child: Text('Save PDF')),
                    PopupMenuItem(value: 'png', child: Text('Save PNG image')),
                    PopupMenuItem(value: 'csv', child: Text('Save CSV')),
                    PopupMenuItem(value: 'share', child: Text('Share PDF')),
                    PopupMenuItem(value: 'print', child: Text('Print PDF')),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: RepaintBoundary(
                key: _reportKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reports & Analytics',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Your financial overview',
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(height: 12),

                    _liveIndicator(),

                    const SizedBox(height: 20),

                    _periodSelector(),

                    const SizedBox(height: 20),

                    _balanceCard(
                      income,
                      expenses,
                      savings,
                    ),

                    const SizedBox(height: 18),

                    // NEW LINE CHART

                    _cashFlowLineChart(items),

                    const SizedBox(height: 18),

                    // SPENDING BAR CHART

                    _spendingChart(
                      items,
                      expenses,
                    ),

                    const SizedBox(height: 18),

                    // FINANCIAL PERFORMANCE

                    _financialPerformance(
                      income,
                      expenses,
                    ),

                    const SizedBox(height: 18),

                    _comparisonCard(
                      income,
                      expenses,
                    ),

                    const SizedBox(height: 18),

                    _monthlyChart(
                      items,
                      'Monthly Income',
                      'income',
                    ),

                    const SizedBox(height: 18),

                    _monthlyChart(
                      items,
                      'Monthly Expenses',
                      'expense',
                    ),

                    const SizedBox(height: 18),

                    _monthlyChart(
                      items,
                      'Monthly Savings',
                      'savings',
                    ),

                    const SizedBox(height: 18),

                    _categoryChart(items),
                    const SizedBox(height: 18),
                    _billFinancialReport(),
                    const SizedBox(height: 18),
                    _goalsReport(),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // =====================================
  // AUTOMATIC REPORT INDICATOR
  // =====================================

  Widget _liveIndicator() {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: green,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        const Text(
          'Automatic reports',
          style: TextStyle(
            color: green,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // =====================================
  // TOTAL CALCULATIONS
  // =====================================

  double _total(
    List<TransactionItem> items,
    bool income,
  ) {
    return items
        .where(
          (item) => income ? item.isIncome : item.isExpense,
        )
        .fold<double>(
          0.0,
          (acc, item) => acc + item.amount,
        );
  }

  // =====================================
  // PERIOD SELECTOR
  // =====================================

  Widget _periodSelector() {
    final periods = [
      TimePeriodFilter.today,
      TimePeriodFilter.thisWeek,
      TimePeriodFilter.thisMonth,
      TimePeriodFilter.allTime,
    ];

    final labels = [
      'Today',
      'Week',
      'Month',
      'All',
    ];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: List.generate(
          periods.length,
          (index) {
            final selected = selectedPeriod == periods[index];

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    selectedPeriod = periods[index];
                    selectedBar = -1;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? green : Colors.transparent,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Center(
                    child: Text(
                      labels[index],
                      style: TextStyle(
                        color: selected ? Colors.white : mutedColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // =====================================
  // COMMON CARD
  // =====================================

  Widget _card(Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: green.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.025,
            ),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _heading(String title) {
    return Text(
      title,
      style: TextStyle(
        color: textColor,
        fontSize: 19,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  // =====================================
  // NET SAVINGS CARD
  // =====================================

  Widget _balanceCard(
    double income,
    double expenses,
    double savings,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            darkGreen,
            secondaryGreen,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text(
                'Net Savings',
                style: TextStyle(
                  color: lightGreen,
                  fontSize: 14,
                ),
              ),
              Spacer(),
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white70,
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatMoney(savings),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 22),
          const Divider(
            color: Colors.white24,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _balanceMetric(
                  'Income',
                  income,
                  Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _balanceMetric(
                  'Expenses',
                  expenses,
                  Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _balanceMetric(
    String title,
    double amount,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              icon,
              color: lightGreen,
              size: 18,
            ),
            const SizedBox(width: 5),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatMoney(amount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // =====================================
  // GROUP TRANSACTIONS BY MONTH
  // =====================================

  List<DateTime> _months(
    List<TransactionItem> items,
  ) {
    if (items.isEmpty) {
      return [];
    }

    final existingMonths = items
        .map(
          (item) => DateTime(
            item.date.year,
            item.date.month,
          ),
        )
        .toSet()
        .toList()
      ..sort();

    final months = <DateTime>[];

    var month = existingMonths.first;

    while (!month.isAfter(existingMonths.last)) {
      months.add(month);

      month = DateTime(
        month.year,
        month.month + 1,
      );
    }

    return months;
  }

  // =====================================
  // AUTOMATIC CHART DATA
  // =====================================

  _ReportSeries _buildSeries(
    List<TransactionItem> items,
  ) {
    final now = DateTime.now();

    late List<String> labels;

    List<DateTime> months = [];

    if (selectedPeriod == TimePeriodFilter.today) {
      labels = [
        '12 AM',
        '4 AM',
        '8 AM',
        '12 PM',
        '4 PM',
        '8 PM',
      ];
    } else if (selectedPeriod == TimePeriodFilter.thisWeek) {
      labels = [
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
        'Sun',
      ];
    } else if (selectedPeriod == TimePeriodFilter.thisMonth) {
      final days = DateUtils.getDaysInMonth(
        now.year,
        now.month,
      );

      labels = List.generate(
        (days / 7).ceil(),
        (index) => 'W${index + 1}',
      );
    } else {
      months = _months(items);

      labels = months.map((month) {
        return DateFormat('MMM yy').format(month);
      }).toList();
    }

    final incomeValues = List<double>.filled(
      labels.length,
      0.0,
    );

    final expenseValues = List<double>.filled(
      labels.length,
      0.0,
    );

    for (final item in items) {
      int index;

      if (selectedPeriod == TimePeriodFilter.today) {
        index = item.date.hour ~/ 4;
      } else if (selectedPeriod == TimePeriodFilter.thisWeek) {
        index = item.date.weekday - 1;
      } else if (selectedPeriod == TimePeriodFilter.thisMonth) {
        index = (item.date.day - 1) ~/ 7;
      } else {
        index = months.indexOf(
          DateTime(
            item.date.year,
            item.date.month,
          ),
        );
      }

      if (index < 0 || index >= labels.length) {
        continue;
      }

      if (item.isIncome) {
        incomeValues[index] += item.amount;
      }

      if (item.isExpense) {
        expenseValues[index] += item.amount;
      }
    }

    return _ReportSeries(
      labels: labels,
      income: incomeValues,
      expenses: expenseValues,
    );
  }

  // =====================================
  // MODERN CASH FLOW LINE CHART
  // =====================================

  Widget _cashFlowLineChart(
    List<TransactionItem> items,
  ) {
    final series = _buildSeries(items);

    final labels = series.labels;

    final incomeValues = series.income;
    final expenseValues = series.expenses;

    final totalIncome = _total(items, true);
    final totalExpenses = _total(items, false);

    final allValues = [
      ...incomeValues,
      ...expenseValues,
    ];

    double highest = 0.0;
    double lowest = 0.0;

    for (final value in allValues) {
      if (value > highest) {
        highest = value;
      }

      if (value < lowest) {
        lowest = value;
      }
    }

    final hasData = allValues.any((value) => value != 0);

    final maxY = highest > 0
        ? highest * 1.25
        : lowest < 0
            ? lowest.abs() * 0.1
            : 1000.0;

    final minY = lowest < 0 ? lowest * 1.2 : 0.0;

    final interval = (maxY - minY) / 4;

    final incomeSpots = List.generate(
      incomeValues.length,
      (index) => FlSpot(
        index.toDouble(),
        incomeValues[index],
      ),
    );

    final expenseSpots = List.generate(
      expenseValues.length,
      (index) => FlSpot(
        index.toDouble(),
        expenseValues[index],
      ),
    );

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _heading(
                  'Cash Flow Trends',
                ),
              ),
              const Icon(
                Icons.show_chart_rounded,
                color: green,
                size: 26,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Income and expense performance',
            style: TextStyle(
              color: mutedColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _trendMetric(
                  'Total Income',
                  totalIncome,
                  green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _trendMetric(
                  'Total Expenses',
                  totalExpenses,
                  expenseColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          if (!hasData)
            _emptyChart()
          else
            SizedBox(
              height: 250,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = (labels.length * 65.0 + 50)
                      .clamp(
                        constraints.maxWidth,
                        double.infinity,
                      )
                      .toDouble();

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: chartWidth,
                      child: LineChart(
                        LineChartData(
                          minX: labels.length == 1 ? -0.5 : 0.0,
                          maxX: labels.length > 1
                              ? (labels.length - 1).toDouble()
                              : 0.5,
                          minY: minY,
                          maxY: maxY,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: interval,
                            getDrawingHorizontalLine: (value) {
                              return FlLine(
                                color: green.withValues(
                                  alpha: 0.12,
                                ),
                                strokeWidth: 1,
                                dashArray: [5, 5],
                              );
                            },
                          ),
                          borderData: FlBorderData(
                            show: false,
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: false,
                              ),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: false,
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 48,
                                interval: interval,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    NumberFormat.compact().format(value),
                                    style: TextStyle(
                                      color: mutedColor,
                                      fontSize: 10,
                                    ),
                                  );
                                },
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 35,
                                interval: 1,
                                getTitlesWidget: (value, meta) {
                                  final index = value.toInt();

                                  if (value != index.toDouble() ||
                                      index < 0 ||
                                      index >= labels.length) {
                                    return const SizedBox.shrink();
                                  }

                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      top: 12,
                                    ),
                                    child: Text(
                                      labels[index],
                                      style: TextStyle(
                                        color: mutedColor,
                                        fontSize: 10,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            enabled: true,
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipColor: (_) => darkGreen,
                              fitInsideHorizontally: true,
                              fitInsideVertically: true,
                              getTooltipItems: (spots) {
                                return spots.map((spot) {
                                  final title = spot.barIndex == 0
                                      ? 'Income'
                                      : 'Expenses';

                                  return LineTooltipItem(
                                    '$title\n'
                                    '${formatMoney(spot.y)}',
                                    const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  );
                                }).toList();
                              },
                            ),
                          ),
                          lineBarsData: [
                            // INCOME LINE

                            LineChartBarData(
                              spots: incomeSpots,
                              isCurved: true,
                              preventCurveOverShooting: true,
                              color: green,
                              barWidth: 3.5,
                              isStrokeCapRound: true,
                              dotData: const FlDotData(
                                show: true,
                              ),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    green.withValues(
                                      alpha: 0.25,
                                    ),
                                    green.withValues(
                                      alpha: 0.01,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // EXPENSE LINE

                            LineChartBarData(
                              spots: expenseSpots,
                              isCurved: true,
                              preventCurveOverShooting: true,
                              color: expenseColor,
                              barWidth: 3,
                              isStrokeCapRound: true,
                              dotData: const FlDotData(
                                show: true,
                              ),
                              belowBarData: BarAreaData(
                                show: false,
                              ),
                            ),
                          ],
                        ),
                        duration: const Duration(
                          milliseconds: 650,
                        ),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _trendLegend(
                'Income',
                green,
              ),
              const SizedBox(width: 24),
              _trendLegend(
                'Expenses',
                expenseColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =====================================
  // TREND SUPPORTING WIDGETS
  // =====================================

  Widget _trendMetric(
    String title,
    double amount,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: mutedColor,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatMoney(amount),
            style: TextStyle(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _trendLegend(
    String title,
    Color color,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(
          title,
          style: TextStyle(
            color: mutedColor,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // =====================================
  // SPENDING INSIGHTS
  // =====================================

  Widget _spendingChart(
    List<TransactionItem> items,
    double expenses,
  ) {
    final series = _buildSeries(items);

    final values = series.expenses;
    final labels = series.labels;

    final hasData = values.any((value) => value != 0);

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _heading(
                  'Spending Insights',
                ),
              ),
              const Icon(
                Icons.insights_rounded,
                color: green,
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'Total Expenses',
            style: TextStyle(
              color: mutedColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            formatMoney(expenses),
            style: TextStyle(
              color: textColor,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 25),
          if (!hasData)
            _emptyChart()
          else
            _modernBarChart(
              values,
              labels,
              interactive: true,
            ),
          if (hasData && selectedBar >= 0 && selectedBar < values.length) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: green.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Text(
                    labels[selectedBar],
                    style: TextStyle(
                      color: textColor,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    formatMoney(values[selectedBar]),
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =====================================
  // MODERN BAR CHART
  // =====================================

  Widget _modernBarChart(
    List<double> values,
    List<String> labels, {
    bool interactive = false,
  }) {
    if (values.isEmpty) {
      return _emptyChart();
    }

    double highest = 0.0;
    double lowest = 0.0;

    for (final value in values) {
      if (value > highest) {
        highest = value;
      }

      if (value < lowest) {
        lowest = value;
      }
    }

    final maxY = highest > 0
        ? highest * 1.2
        : lowest < 0
            ? lowest.abs() * 0.1
            : 1000.0;

    final minY = lowest < 0 ? lowest * 1.2 : 0.0;

    return SizedBox(
      height: 220,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chartWidth = (values.length * 58.0)
              .clamp(
                constraints.maxWidth,
                double.infinity,
              )
              .toDouble();

          final barWidth =
              (chartWidth / values.length * 0.60).clamp(6.0, 32.0).toDouble();

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              child: BarChart(
                BarChartData(
                  minY: minY,
                  maxY: maxY,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(
                    show: false,
                  ),
                  borderData: FlBorderData(
                    show: false,
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 35,
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index < 0 || index >= labels.length) {
                            return const SizedBox.shrink();
                          }

                          return Padding(
                            padding: const EdgeInsets.only(
                              top: 12,
                            ),
                            child: Text(
                              labels[index],
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchCallback: (event, response) {
                      if (interactive && event is FlTapUpEvent) {
                        setState(() {
                          selectedBar =
                              response?.spot?.touchedBarGroupIndex ?? -1;
                        });
                      }
                    },
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => darkGreen,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItem: (
                        group,
                        groupIndex,
                        rod,
                        rodIndex,
                      ) {
                        return BarTooltipItem(
                          formatMoney(rod.toY),
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ),
                  barGroups: List.generate(
                    values.length,
                    (index) {
                      final value = values[index];

                      final highlighted =
                          (interactive && selectedBar == index) ||
                              (value == highest && highest > 0);

                      final color = value < 0
                          ? red
                          : highlighted
                              ? green
                              : lightGreen;

                      return BarChartGroupData(
                        x: index,
                        barRods: [
                          BarChartRodData(
                            toY: value,
                            width: barWidth,
                            borderRadius: BorderRadius.circular(10),
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                color.withValues(
                                  alpha: 0.60,
                                ),
                                color,
                              ],
                            ),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: minY == 0,
                              toY: maxY,
                              color: green.withValues(
                                alpha: 0.06,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                duration: const Duration(
                  milliseconds: 450,
                ),
                curve: Curves.easeOutCubic,
              ),
            ),
          );
        },
      ),
    );
  }

  // =====================================
  // FINANCIAL PERFORMANCE LINEAR BARS
  // =====================================

  Widget _financialPerformance(
    double income,
    double expenses,
  ) {
    final savings = income - expenses;

    final maximum = [
      income.abs(),
      expenses.abs(),
      savings.abs(),
      1.0,
    ].reduce(
      (a, b) => a > b ? a : b,
    );

    final savingsRate = income > 0 ? savings / income * 100 : 0.0;

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _heading(
                  'Financial Performance',
                ),
              ),
              const Icon(
                Icons.analytics_outlined,
                color: green,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Track your financial performance',
            style: TextStyle(
              color: mutedColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 25),
          _performanceBar(
            'Total Income',
            income,
            maximum,
            green,
            Icons.arrow_downward_rounded,
          ),
          const SizedBox(height: 22),
          _performanceBar(
            'Total Expenses',
            expenses,
            maximum,
            const Color(0xFFA8CE93),
            Icons.arrow_upward_rounded,
          ),
          const SizedBox(height: 22),
          _performanceBar(
            'Net Savings',
            savings,
            maximum,
            savings < 0 ? red : expenseColor,
            Icons.savings_outlined,
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  savings < 0
                      ? Icons.trending_down_rounded
                      : Icons.trending_up_rounded,
                  color: savings < 0 ? red : green,
                  size: 30,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Savings Rate',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        income > 0
                            ? '${savingsRate.toStringAsFixed(1)}%'
                            : 'N/A',
                        style: TextStyle(
                          color: savings < 0 ? red : green,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _performanceBar(
    String title,
    double amount,
    double maximum,
    Color color,
    IconData icon,
  ) {
    final progress = (amount.abs() / maximum).clamp(0.0, 1.0).toDouble();

    return Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(
                  alpha: 0.12,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: color,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatMoney(amount),
                  style: TextStyle(
                    color: amount < 0 ? red : textColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _animatedProgress(
          progress,
          color,
        ),
      ],
    );
  }

  // =====================================
  // ANIMATED LINEAR PROGRESS BAR
  // =====================================

  Widget _animatedProgress(
    double progress,
    Color color,
  ) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0,
        end: progress.clamp(0.0, 1.0).toDouble(),
      ),
      duration: const Duration(
        milliseconds: 650,
      ),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 12,
            backgroundColor: green.withValues(alpha: 0.08),
            valueColor: AlwaysStoppedAnimation<Color>(
              color,
            ),
          ),
        );
      },
    );
  }

  // =====================================
  // INCOME VS EXPENSES
  // =====================================

  Widget _comparisonCard(
    double income,
    double expenses,
  ) {
    final maximum = [
      income.abs(),
      expenses.abs(),
      1.0,
    ].reduce(
      (a, b) => a > b ? a : b,
    );

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('Income vs Expenses'),
          const SizedBox(height: 24),
          _comparisonRow(
            'Income',
            income,
            maximum,
            green,
          ),
          const SizedBox(height: 22),
          _comparisonRow(
            'Expenses',
            expenses,
            maximum,
            const Color(0xFFB4D99D),
          ),
        ],
      ),
    );
  }

  Widget _comparisonRow(
    String title,
    double amount,
    double maximum,
    Color color,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              title,
              style: TextStyle(
                color: mutedColor,
              ),
            ),
            const Spacer(),
            Text(
              formatMoney(amount),
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _animatedProgress(
          amount.abs() / maximum,
          color,
        ),
      ],
    );
  }

  // =====================================
  // AUTOMATIC MONTHLY REPORTS
  // =====================================

  Widget _monthlyChart(
    List<TransactionItem> items,
    String title,
    String type,
  ) {
    final months = _months(items);

    final values = months.map((month) {
      final monthlyItems = items.where((item) {
        return item.date.year == month.year && item.date.month == month.month;
      }).toList();

      final income = _total(
        monthlyItems,
        true,
      );

      final expense = _total(
        monthlyItems,
        false,
      );

      if (type == 'income') {
        return income;
      }

      if (type == 'expense') {
        return expense;
      }

      return income - expense;
    }).toList();

    final labels = months.map((month) {
      return DateFormat('MMM yy').format(month);
    }).toList();

    final total = values.fold<double>(
      0.0,
      (acc, value) => acc + value,
    );

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(title),
          const SizedBox(height: 6),
          Text(
            'Based on selected period',
            style: TextStyle(
              color: mutedColor,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            formatMoney(total),
            style: TextStyle(
              color: total < 0 ? red : textColor,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 25),
          if (values.isEmpty || values.every((value) => value == 0))
            _emptyChart()
          else
            _modernBarChart(
              values,
              labels,
            ),
        ],
      ),
    );
  }

  // =====================================
  // CATEGORY DONUT CHART
  // =====================================

  Widget _categoryChart(
    List<TransactionItem> items,
  ) {
    final categories = <String, double>{};

    for (final item in items) {
      if (item.isExpense && item.amount > 0) {
        categories[item.categoryId] =
            (categories[item.categoryId] ?? 0.0) + item.amount;
      }
    }

    final entries = categories.entries.toList()
      ..sort(
        (a, b) => b.value.compareTo(a.value),
      );

    final total = entries.fold<double>(
      0.0,
      (acc, item) => acc + item.value,
    );

    const colors = [
      Color(0xFF24492F),
      Color(0xFF65AD42),
      Color(0xFF91C66D),
      Color(0xFFB4D99D),
      Color(0xFFD6EBCB),
      Color(0xFFE5B96B),
    ];

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _heading(
                  'Category-wise Expenses',
                ),
              ),
              const Icon(
                Icons.donut_large_rounded,
                color: green,
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (total <= 0)
            _emptyChart()
          else ...[
            SizedBox(
              height: 220,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      centerSpaceRadius: 65,
                      sectionsSpace: 4,
                      startDegreeOffset: -90,
                      sections: List.generate(
                        entries.length,
                        (index) {
                          return PieChartSectionData(
                            value: entries[index].value,
                            color: colors[index % colors.length],
                            radius: 28,
                            showTitle: false,
                          );
                        },
                      ),
                    ),
                    duration: const Duration(
                      milliseconds: 450,
                    ),
                    curve: Curves.easeOutCubic,
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Total Spent',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Rs. ${NumberFormat.compact().format(total)}',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ...List.generate(
              entries.length,
              (index) {
                final item = entries[index];

                final percentage = item.value / total * 100;

                final color = colors[index % colors.length];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.key,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            formatMoney(item.value),
                            style: TextStyle(
                              color: textColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 42,
                            child: Text(
                              '${percentage.toStringAsFixed(0)}%',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _animatedProgress(
                        item.value / total,
                        color,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  // =====================================
  // EMPTY STATE
  // =====================================

  Widget _billFinancialReport() {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, auth) {
        final user = auth.data;
        if (user == null) {
          _billsReady = false;
          _latestBillReport = null;
          _reportStream = null;
          _reportUid = null;
          return _card(Text('Sign in to view bill reports',
              style: TextStyle(color: mutedColor)));
        }
        final now = DateTime.now();
        final month = DateTime(now.year, now.month);
        if (_reportStream == null ||
            _reportUid != user.uid ||
            _reportMonth != month) {
          _billsReady = false;
          _latestBillReport = null;
          _reportUid = user.uid;
          _reportMonth = month;
          _reportStream = _reportService.watchReport(month);
        }
        return StreamBuilder<ReportData>(
          key: ValueKey('${user.uid}-${month.toIso8601String()}'),
          stream: _reportStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              _billsReady = false;
              _latestBillReport = null;
              return _card(Text('Unable to load bill report',
                  style: const TextStyle(color: red)));
            }
            if (!snapshot.hasData) {
              return _card(
                  const Center(child: CircularProgressIndicator(color: green)));
            }
            final report = snapshot.data!;
            _latestBillReport = report;
            _billsReady = true;
            final paidBills = report.bills.where((bill) => bill.isPaid);
            final unpaidBills = report.bills.where((bill) => !bill.isPaid);
            final paid =
                paidBills.fold<double>(0, (acc, bill) => acc + bill.amount);
            final unpaid =
                unpaidBills.fold<double>(0, (acc, bill) => acc + bill.amount);
            final total = paid + unpaid;
            final maximum = total > 0 ? total : 1.0;
            final progress =
                total > 0 ? (paid / total).clamp(0.0, 1.0).toDouble() : 0.0;
            return _card(Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: _heading('Bill Payment Report')),
                  const Icon(Icons.receipt_long_rounded, color: green),
                ]),
                const SizedBox(height: 8),
                Text(DateFormat('MMMM yyyy').format(report.month),
                    style: TextStyle(color: mutedColor)),
                const SizedBox(height: 20),
                Text('Total Bills', style: TextStyle(color: mutedColor)),
                const SizedBox(height: 8),
                Text(formatMoney(total),
                    style: TextStyle(
                        color: textColor,
                        fontSize: 28,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                _performanceBar('Paid Bills', paid, maximum, green,
                    Icons.check_circle_outline),
                const SizedBox(height: 22),
                _performanceBar('Unpaid Bills', unpaid, maximum, red,
                    Icons.pending_actions),
                const SizedBox(height: 24),
                Text('Payment Progress',
                    style: TextStyle(
                        color: textColor, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text('${(progress * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(
                        color: green,
                        fontSize: 26,
                        fontWeight: FontWeight.bold)),
                _animatedProgress(progress, green),
                const SizedBox(height: 8),
                Text('${paidBills.length} paid / ${unpaidBills.length} unpaid',
                    style: TextStyle(color: mutedColor)),
                const SizedBox(height: 24),
                _heading('Upcoming Reminders'),
                const SizedBox(height: 12),
                if (report.upcomingReminders.isEmpty)
                  Text('No upcoming bill reminders',
                      style: TextStyle(color: mutedColor))
                else
                  ...report.upcomingReminders.map((bill) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.notifications_outlined,
                            color: green),
                        title:
                            Text(bill.name, style: TextStyle(color: textColor)),
                        subtitle: Text(
                            DateFormat('dd MMM yyyy')
                                .format(bill.reminderDate ?? bill.dueDate),
                            style: TextStyle(color: mutedColor)),
                        trailing: Text(formatMoney(bill.amount),
                            style: const TextStyle(color: green)),
                      )),
              ],
            ));
          },
        );
      },
    );
  }

  Widget _goalsReport() {
    return Consumer<GoalProvider>(builder: (context, provider, _) {
      if (provider.isLoading) {
        return _card(
            const Center(child: CircularProgressIndicator(color: green)));
      }
      if (provider.error != null) {
        return _card(
            Text('Unable to load goals', style: TextStyle(color: mutedColor)));
      }
      final goals = provider.goals;
      final saved =
          goals.fold<double>(0, (acc, goal) => acc + goal.savedAmount);
      final target =
          goals.fold<double>(0, (acc, goal) => acc + goal.targetAmount);
      final progress =
          target > 0 ? (saved / target).clamp(0.0, 1.0).toDouble() : 0.0;
      return _card(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading('Savings Goals'),
        const SizedBox(height: 8),
        Text('All goals - independent of transaction filter',
            style: TextStyle(color: mutedColor)),
        const SizedBox(height: 16),
        Text('${formatMoney(saved)} / ${formatMoney(target)}',
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _animatedProgress(progress, green),
        Text('${(progress * 100).toStringAsFixed(1)}%',
            style: TextStyle(color: textColor)),
        if (goals.isEmpty) const Text('No savings goals yet'),
        for (final goal in goals) ...[
          const SizedBox(height: 20),
          _performanceBar(
              goal.name,
              goal.savedAmount,
              goal.targetAmount > 0 ? goal.targetAmount : 1.0,
              green,
              Icons.flag_outlined),
          Text('Target: ${formatMoney(goal.targetAmount)}',
              style: TextStyle(color: mutedColor)),
        ],
      ]));
    });
  }

  String get _periodLabel => switch (selectedPeriod) {
        TimePeriodFilter.today => 'Today',
        TimePeriodFilter.thisWeek => 'This week',
        TimePeriodFilter.thisMonth => 'This month',
        TimePeriodFilter.allTime => 'All time',
      };

  String _csvCell(Object? value) {
    var text = value?.toString() ?? '';
    if (RegExp(r'^[\s]*[=+@-]|^[\t\r\n]').hasMatch(text)) {
      text = "'$text";
    }
    return '"${text.replaceAll('"', '""')}"';
  }

  Future<Uint8List> _captureReport() async {
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _reportKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null || boundary.size.isEmpty) {
      throw StateError('Report is not ready');
    }
    // Limit bitmap dimensions and memory for long reports.
    final longest = boundary.size.longestSide;
    final ratio = (12000 / longest).clamp(0.1, 2.0).toDouble();
    final image = await boundary.toImage(pixelRatio: ratio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw StateError('Image capture failed');
      }
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _buildPdf(
      List<TransactionItem> items, ReportData bills, GoalProvider goals) async {
    final doc = pw.Document();
    final font = await PdfGoogleFonts.notoSansRegular();
    final bold = await PdfGoogleFonts.notoSansBold();
    final income = _total(items, true);
    final expenses = _total(items, false);
    final goalRows = goals.goals
        .map((g) =>
            [g.name, formatMoney(g.savedAmount), formatMoney(g.targetAmount)])
        .toList();
    final billRows = bills.bills
        .map((b) => [
              b.name,
              DateFormat('yyyy-MM-dd').format(b.dueDate),
              formatMoney(b.amount),
              b.isPaid ? 'Paid' : 'Unpaid'
            ])
        .toList();
    final transactionRows = items
        .map((t) => [
              DateFormat('yyyy-MM-dd').format(t.date),
              t.title,
              t.isIncome ? 'Income' : 'Expense',
              t.categoryId,
              formatMoney(t.amount)
            ])
        .toList();
    final series = _buildSeries(items);
    final chartRows = List.generate(
        series.labels.length,
        (i) => [
              series.labels[i],
              formatMoney(series.income[i]),
              formatMoney(series.expenses[i])
            ]);
    final period = _periodLabel;
    doc.addPage(pw.MultiPage(
      maxPages: 1000,
      pageFormat: PdfPageFormat.a4,
      theme: pw.ThemeData.withFont(base: font, bold: bold),
      footer: (ctx) => pw.Text(
          'SmartSpent | Page ${ctx.pageNumber} of ${ctx.pagesCount}',
          style: const pw.TextStyle(fontSize: 9)),
      build: (_) => [
        pw.Header(
            level: 0,
            child: pw.Text('SmartSpent Financial Report',
                style: pw.TextStyle(
                    color: PdfColor.fromInt(0xFF24492F),
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold))),
        pw.Text(
            'Period: $period | Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}'),
        pw.SizedBox(height: 12),
        pw.Text('Income: ${formatMoney(income)}'),
        pw.Text('Expenses: ${formatMoney(expenses)}'),
        pw.Text('Net savings: ${formatMoney(income - expenses)}'),
        pw.Header(level: 1, child: pw.Text('Cash flow breakdown')),
        if (chartRows.isNotEmpty)
          pw.TableHelper.fromTextArray(
              headers: ['Period', 'Income', 'Expenses'], data: chartRows),
        pw.Header(
            level: 1,
            child: pw.Text(
                'Bills - ${DateFormat('MMMM yyyy').format(bills.month)}')),
        pw.Text(
            'Paid: ${formatMoney(bills.paidBillAmount)} | Unpaid: ${formatMoney(bills.unpaidBillAmount)}'),
        if (billRows.isNotEmpty)
          pw.TableHelper.fromTextArray(
              headers: ['Bill', 'Due date', 'Amount', 'Status'],
              data: billRows),
        pw.Header(level: 1, child: pw.Text('Upcoming reminders')),
        for (final b in bills.upcomingReminders)
          pw.Text(
              '${b.name} - ${DateFormat('yyyy-MM-dd').format(b.reminderDate ?? b.dueDate)} - ${formatMoney(b.amount)}'),
        pw.Header(level: 1, child: pw.Text('Savings goals - all goals')),
        if (goalRows.isNotEmpty)
          pw.TableHelper.fromTextArray(
              headers: ['Goal', 'Saved', 'Target'], data: goalRows),
        pw.Header(level: 1, child: pw.Text('Transactions')),
        if (transactionRows.isNotEmpty)
          pw.TableHelper.fromTextArray(
              headers: ['Date', 'Title', 'Type', 'Category', 'Amount'],
              data: transactionRows)
        else
          pw.Text('No transactions'),
      ],
    ));
    return doc.save();
  }

  Future<void> _export(String action, List<TransactionItem> items) async {
    if (_exporting) {
      return;
    }
    final goals = context.read<GoalProvider>();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final messenger = ScaffoldMessenger.of(context);
    if (uid == null ||
        (action != 'csv' &&
            (!_billsReady ||
                _latestBillReport == null ||
                _reportUid != uid ||
                goals.isLoading ||
                goals.error != null))) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Sign in and wait for report data to load.')));
      return;
    }
    final report = _latestBillReport;
    final records = List<TransactionItem>.of(items);
    final name =
        'SmartSpent_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}';
    setState(() => _exporting = true);
    try {
      if (action == 'png') {
        final bytes = await _captureReport();
        if (FirebaseAuth.instance.currentUser?.uid != uid) {
          throw StateError('Session changed');
        }
        await FileSaver.instance.saveFile(
            name: name,
            bytes: bytes,
            fileExtension: 'png',
            mimeType: MimeType.png);
      } else if (action == 'csv') {
        final rows = <List<Object?>>[
          ['Date', 'Title', 'Type', 'Category', 'Amount'],
          ...records.map((t) => <Object?>[
                DateFormat('yyyy-MM-dd').format(t.date),
                t.title,
                t.isIncome ? 'income' : 'expense',
                t.categoryId,
                t.amount
              ])
        ];
        final bytes = Uint8List.fromList([
          0xEF,
          0xBB,
          0xBF,
          ...utf8
              .encode(rows.map((r) => r.map(_csvCell).join(',')).join('\r\n'))
        ]);
        await FileSaver.instance.saveFile(
            name: name,
            bytes: bytes,
            fileExtension: 'csv',
            mimeType: MimeType.csv);
      } else {
        final bytes = await _buildPdf(records, report!, goals);
        if (FirebaseAuth.instance.currentUser?.uid != uid) {
          throw StateError('Session changed');
        }
        if (action == 'share') {
          await SharePlus.instance.share(ShareParams(
              files: [XFile.fromData(bytes, mimeType: 'application/pdf')],
              fileNameOverrides: ['$name.pdf']));
        } else if (action == 'print') {
          await Printing.layoutPdf(
              onLayout: (_) async => bytes, name: '$name.pdf');
        } else {
          await FileSaver.instance.saveFile(
              name: name,
              bytes: bytes,
              fileExtension: 'pdf',
              mimeType: MimeType.pdf);
        }
      }
      if (mounted) {
        messenger.showSnackBar(const SnackBar(
            content: Text(
                'Export request completed. Check downloads or the selected destination.')));
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(const SnackBar(
            content:
                Text('Export failed. Check your connection and try again.')));
      }
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Widget _emptyChart() {
    return SizedBox(
      height: 160,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bar_chart_rounded,
              size: 44,
              color: green.withValues(
                alpha: 0.35,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No transaction data available',
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================
// REPORT CHART DATA MODEL
// =====================================

class _ReportSeries {
  final List<String> labels;

  final List<double> income;

  final List<double> expenses;

  const _ReportSeries({
    required this.labels,
    required this.income,
    required this.expenses,
  });
}
