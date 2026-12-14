import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../providers/transaction_provider.dart';
import '../models/transaction_model.dart';
import '../widget/reports/category_chart.dart';
import '../widget/reports/cash_flow_chart.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  TimePeriodFilter selectedPeriod = TimePeriodFilter.allTime;

  int selectedBar = -1;

  static const green = Color(0xFF65AD42);
  static const darkGreen = Color(0xFF24492F);
  static const lightGreen = Color(0xFFCDE8BD);
  static const red = Color(0xFFEF6464);

  final money = NumberFormat('#,##0.00');

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get cardColor => isDark ? const Color(0xFF202C24) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  Color get mutedColor =>
      isDark ? const Color(0xFFA5B4A7) : const Color(0xFF84927F);

  // =====================================
  // AUTOMATIC DATA CONNECTION
  // =====================================

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        // Get actual Income and Expense records
        final allTransactions = [
          ...provider.incomeTransactions,
          ...provider.expenseTransactions,
        ];

        // Apply selected period
        final items = provider.filterByPeriod(
          allTransactions,
          selectedPeriod,
        );

        // Calculate actual values
        final income = _total(items, true);
        final expenses = _total(items, false);
        final savings = income - expenses;

        return Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF),
          body: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16),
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
                  const SizedBox(height: 18),
                  _incomeSavingsChart(items),
                  const SizedBox(height: 18),
                  _balanceCard(
                    income,
                    expenses,
                    savings,
                  ),
                  const SizedBox(height: 18),
                  _comparisonCard(
                    income,
                    expenses,
                  ),
                  const SizedBox(height: 18),
                  _categoryChart(items),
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
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =====================================
  // AUTOMATIC UPDATE INDICATOR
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
          (sum, item) => sum + item.amount,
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
        children: List.generate(periods.length, (index) {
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
        }),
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
            Color(0xFF24492F),
            Color(0xFF477A3C),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text(
                'Net savings',
                style: TextStyle(
                  color: Color(0xFFD6E8CF),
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
              'Rs. ${money.format(savings)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 22),
          const Divider(color: Colors.white24),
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
            'Rs. ${money.format(amount)}',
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
  // INCOME AND SAVINGS LINE CHART
  // =====================================

  Widget _incomeSavingsChart(List<TransactionItem> items) {
    if (items.isEmpty) {
      return _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_heading('Income & Savings'), _emptyChart()],
      ));
    }
    final now = DateTime.now();
    final List<String> labels;
    final int Function(DateTime) bucket;
    if (selectedPeriod == TimePeriodFilter.today) {
      labels = ['12 AM', '4 AM', '8 AM', '12 PM', '4 PM', '8 PM'];
      bucket = (date) => date.hour ~/ 4;
    } else if (selectedPeriod == TimePeriodFilter.thisWeek) {
      labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      bucket = (date) => date.weekday - 1;
    } else if (selectedPeriod == TimePeriodFilter.thisMonth) {
      labels = List.generate(DateUtils.getDaysInMonth(now.year, now.month),
          (index) => '${index + 1}');
      bucket = (date) => date.day - 1;
    } else {
      final months = _months(items);
      labels =
          months.map((month) => DateFormat('MMM yy').format(month)).toList();
      bucket = (date) => months.indexOf(DateTime(date.year, date.month));
    }
    final income = List<double>.filled(labels.length, 0.0);
    final expenses = List<double>.filled(labels.length, 0.0);
    for (final item in items) {
      final index = bucket(item.date);
      if (index < 0 || index >= labels.length || !item.amount.isFinite) {
        continue;
      }
      if (item.isIncome) income[index] += item.amount;
      if (item.isExpense) expenses[index] += item.amount;
    }
    return CashFlowChart(
      labels: labels,
      incomeValues: income,
      savingsValues:
          List.generate(labels.length, (i) => income[i] - expenses[i]),
    );
  }

  // =====================================
  // AUTOMATIC BAR CHART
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
          final chartWidth = (values.length * 48.0)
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
                          'Rs. ${money.format(rod.toY)}',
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
  // INCOME VS EXPENSES
  // =====================================

  Widget _comparisonCard(
    double income,
    double expenses,
  ) {
    final maximum = [
      income,
      expenses,
      1.0,
    ].reduce((a, b) => a > b ? a : b);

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
              'Rs. ${money.format(amount)}',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0,
              end: (amount / maximum).clamp(0.0, 1.0).toDouble(),
            ),
            duration: const Duration(
              milliseconds: 450,
            ),
            builder: (context, value, child) {
              return LinearProgressIndicator(
                value: value,
                minHeight: 14,
                backgroundColor: green.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              );
            },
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
    return items
        .map(
          (item) => DateTime(
            item.date.year,
            item.date.month,
          ),
        )
        .toSet()
        .toList()
      ..sort();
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

      final income = _total(monthlyItems, true);
      final expense = _total(monthlyItems, false);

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
      (sum, value) => sum + value,
    );

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading(title),
          const SizedBox(height: 12),
          Text(
            'Rs. ${money.format(total)}',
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
            _modernBarChart(values, labels),
        ],
      ),
    );
  }

  // =====================================
  // AUTOMATIC CATEGORY DONUT CHART
  // =====================================

  Widget _categoryChart(List<TransactionItem> items) {
    final totals = <String, double>{};
    for (final item in items) {
      if (!item.isExpense || !item.amount.isFinite || item.amount <= 0) {
        continue;
      }
      final name = item.category.name.trim();
      final category = name.isEmpty ? 'Other' : name;
      totals.update(category, (value) => value + item.amount,
          ifAbsent: () => item.amount);
    }
    return CategoryChart(categoryTotals: totals);
  }

  // =====================================
  // EMPTY STATE
  // =====================================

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

