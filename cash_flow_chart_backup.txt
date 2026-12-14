import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../models/report_model.dart';

class CashFlowChart extends StatefulWidget {
  final ReportData report;

  const CashFlowChart({
    super.key,
    required this.report,
  });

  @override
  State<CashFlowChart> createState() => _CashFlowChartState();
}

class _CashFlowChartState extends State<CashFlowChart> {
  String selectedPeriod = 'Week';

  static const incomeColor = Color(0xFF65AD42);
  static const expenseColor = Color(0xFFE35D6A);
  static const savingsColor = Color(0xFF4799D8);
  static const darkGreen = Color(0xFF24492F);

  final money = NumberFormat('#,##0.00', 'en_US');

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get cardColor => isDark ? const Color(0xFF202C24) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  Color get mutedColor => isDark ? Colors.white60 : Colors.black54;

  int get daysInMonth => DateTime(
        widget.report.month.year,
        widget.report.month.month + 1,
        0,
      ).day;

  int get bucketCount =>
      selectedPeriod == 'Week' ? (daysInMonth / 7).ceil() : daysInMonth;

  // Calculate income and expenses
  List<double> calculateTotals(bool income) {
    final values = List<double>.filled(bucketCount, 0);

    for (final item in widget.report.transactions) {
      if (item.date.year != widget.report.month.year ||
          item.date.month != widget.report.month.month) {
        continue;
      }

      if (income ? !item.isIncome : !item.isExpense) {
        continue;
      }

      if (!item.amount.isFinite || item.amount <= 0) {
        continue;
      }

      final index = selectedPeriod == 'Week'
          ? (item.date.day - 1) ~/ 7
          : item.date.day - 1;

      values[index] += item.amount;
    }

    // Cumulative monthly totals
    if (selectedPeriod == 'Month') {
      for (int i = 1; i < values.length; i++) {
        values[i] += values[i - 1];
      }
    }

    return values;
  }

  List<FlSpot> createSpots(List<double> values) {
    return List.generate(
      values.length,
      (index) => FlSpot(
        index.toDouble(),
        values[index],
      ),
    );
  }

  // Create modern line chart
  LineChartBarData buildLine(
    List<double> values,
    Color color,
  ) {
    return LineChartBarData(
      spots: createSpots(values),
      color: color,
      isCurved: true,
      curveSmoothness: 0.25,
      preventCurveOverShooting: true,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: FlDotData(
        show: selectedPeriod == 'Week',
      ),
      belowBarData: BarAreaData(
        show: color == incomeColor,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.20),
            color.withValues(alpha: 0.01),
          ],
        ),
      ),
    );
  }

  String compactAmount(double value) {
    if (value.abs() >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }

    if (value.abs() >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }

    return value.toStringAsFixed(0);
  }

  String periodDescription() {
    switch (selectedPeriod) {
      case 'Day':
        return 'Daily totals for the selected month';

      case 'Week':
        return 'Weekly totals for the selected month';

      case 'Month':
        return 'Cumulative totals for the selected month';

      default:
        return 'Track your financial cash flow';
    }
  }

  @override
  Widget build(BuildContext context) {
    final income = calculateTotals(true);
    final expenses = calculateTotals(false);

    final savings = List<double>.generate(
      income.length,
      (index) => income[index] - expenses[index],
    );

    double highest = 0;
    double lowestSavings = 0;
    double highestSavings = 0;

    for (final value in [...income, ...expenses]) {
      if (value > highest) {
        highest = value;
      }
    }

    for (final value in savings) {
      if (value < lowestSavings) {
        lowestSavings = value;
      }

      if (value > highestSavings) {
        highestSavings = value;
      }
    }

    final maxY = highest == 0 ? 1000.0 : highest * 1.25;

    final totalIncome = selectedPeriod == 'Month'
        ? income.last
        : income.fold<double>(0, (a, b) => a + b);

    final totalExpenses = selectedPeriod == 'Month'
        ? expenses.last
        : expenses.fold<double>(0, (a, b) => a + b);

    final balance = totalIncome - totalExpenses;

    final savingsMinY = lowestSavings < 0 ? lowestSavings * 1.20 : 0.0;

    final savingsMaxY = highestSavings > 0
        ? highestSavings * 1.20
        : lowestSavings < 0
            ? 0.0
            : 1000.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: incomeColor.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeader(
            'Income vs Expenses',
            periodDescription(),
            Icons.show_chart_rounded,
            incomeColor,
          ),

          const SizedBox(height: 24),

          // Period filters
          Row(
            children: [
              buildFilter('Day'),
              const SizedBox(width: 8),
              buildFilter('Week'),
              const SizedBox(width: 8),
              buildFilter('Month'),
            ],
          ),

          const SizedBox(height: 20),

          // Income and expense summary
          Row(
            children: [
              Expanded(
                child: buildAmountCard(
                  'Total Income',
                  totalIncome,
                  incomeColor,
                  Icons.arrow_downward_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: buildAmountCard(
                  'Total Expenses',
                  totalExpenses,
                  expenseColor,
                  Icons.arrow_upward_rounded,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              buildLegend('Income', incomeColor),
              buildLegend('Expenses', expenseColor),
            ],
          ),

          const SizedBox(height: 20),

          // Dual line chart
          if (highest == 0)
            buildEmpty()
          else
            buildChart(
              lines: [
                buildLine(income, incomeColor),
                buildLine(expenses, expenseColor),
              ],
              minY: 0,
              maxY: maxY,
              height: 240,
              labels: const [
                'Income',
                'Expenses',
              ],
            ),

          const SizedBox(height: 24),

          Divider(
            color: mutedColor.withValues(alpha: 0.15),
          ),

          const SizedBox(height: 20),

          // Savings trend section
          buildHeader(
            'Savings Trend',
            selectedPeriod == 'Month'
                ? 'Cumulative income minus expenses'
                : 'Income minus expenses per period',
            Icons.trending_up_rounded,
            savingsColor,
          ),

          const SizedBox(height: 20),

          buildLegend(
            'Net Savings',
            savingsColor,
          ),

          const SizedBox(height: 20),

          // Savings line chart
          if (highest == 0)
            buildEmpty()
          else
            buildChart(
              lines: [
                buildLine(
                  savings,
                  savingsColor,
                ),
              ],
              minY: savingsMinY,
              maxY: savingsMaxY,
              height: 210,
              labels: const ['Savings'],
            ),

          const SizedBox(height: 24),

          // Net savings summary
          buildBalanceCard(balance),
        ],
      ),
    );
  }

  // Section header
  Widget buildHeader(
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: color,
            size: 26,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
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
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Reusable line chart
  Widget buildChart({
    required List<LineChartBarData> lines,
    required double minY,
    required double maxY,
    required double height,
    required List<String> labels,
  }) {
    final interval = (maxY - minY) / 4;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (bucketCount - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: mutedColor.withValues(
                  alpha: 0.15,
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
                    compactAmount(value),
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
                reservedSize: 32,
                interval: selectedPeriod == 'Week' ? 1 : 5,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();

                  if (index < 0 ||
                      index >= bucketCount ||
                      value != index.toDouble()) {
                    return const SizedBox.shrink();
                  }

                  return Padding(
                    padding: const EdgeInsets.only(
                      top: 10,
                    ),
                    child: Text(
                      selectedPeriod == 'Week'
                          ? 'W${index + 1}'
                          : '${index + 1}',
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
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => darkGreen,
              getTooltipItems: (spots) {
                return spots.map((spot) {
                  final index = spot.x.toInt();

                  final period = selectedPeriod == 'Week'
                      ? 'Week ${index + 1}'
                      : 'Day ${index + 1}';

                  return LineTooltipItem(
                    '$period\n'
                    '${labels[spot.barIndex]}\n'
                    'Rs. ${money.format(spot.y)}',
                    const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: lines,
        ),
        duration: const Duration(
          milliseconds: 300,
        ),
        curve: Curves.easeInOut,
      ),
    );
  }

  // Day, Week and Month filters
  Widget buildFilter(String period) {
    final selected = selectedPeriod == period;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            selectedPeriod = period;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(
            milliseconds: 200,
          ),
          padding: const EdgeInsets.symmetric(
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: selected ? incomeColor : incomeColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              period,
              style: TextStyle(
                color: selected ? Colors.white : textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Chart legend
  Widget buildLegend(
    String label,
    Color color,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // Income and expense cards
  Widget buildAmountCard(
    String label,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              color: mutedColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Rs. ${money.format(amount)}',
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Net savings card
  Widget buildBalanceCard(double balance) {
    final positive = balance >= 0;

    final color = positive ? incomeColor : expenseColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              positive
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Net Savings',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Rs. ${money.format(balance)}',
                    style: TextStyle(
                      color: color,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  balance == 0
                      ? 'Income and expenses are equal'
                      : positive
                          ? 'Income exceeds expenses'
                          : 'Expenses exceed income',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Empty state
  Widget buildEmpty() {
    return SizedBox(
      height: 160,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 65,
              height: 65,
              decoration: BoxDecoration(
                color: incomeColor.withValues(
                  alpha: 0.10,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.show_chart_rounded,
                size: 35,
                color: incomeColor,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No transactions available',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Add income or expense transactions',
              textAlign: TextAlign.center,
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
