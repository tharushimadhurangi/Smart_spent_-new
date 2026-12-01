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
  int selectedIndex = -1;

  final money = NumberFormat('#,##0.00');

  static const incomeColor = Color(0xFFB9F568);
  static const expenseColor = Color(0xFFF87171);

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get cardColor => isDark ? const Color(0xFF202923) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF111713);

  Color get green => isDark ? incomeColor : const Color(0xFF568C32);

  Color get secondaryColor =>
      isDark ? const Color(0xFFA0ADA3) : const Color(0xFF778078);

  @override
  void didUpdateWidget(covariant CashFlowChart oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.report.month != widget.report.month) {
      selectedIndex = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;

    final days = DateUtils.getDaysInMonth(
      report.month.year,
      report.month.month,
    );

    final weekCount = (days / 7).ceil();

    final incomes = List<double>.filled(weekCount, 0);
    final expenses = List<double>.filled(weekCount, 0);

    // Calculate weekly income and expenses

    for (final item in report.transactions) {
      if (item.date.year != report.month.year ||
          item.date.month != report.month.month) {
        continue;
      }

      final index = (item.date.day - 1) ~/ 7;

      if (item.isIncome) {
        incomes[index] += item.amount.abs();
      } else if (item.isExpense) {
        expenses[index] += item.amount.abs();
      }
    }

    // Calculate chart maximum value

    double highest = 0;

    for (final value in [...incomes, ...expenses]) {
      if (value > highest) {
        highest = value;
      }
    }

    final maxY = highest == 0 ? 1000.0 : highest * 1.25;

    final interval = maxY / 4;

    final hasSelection = selectedIndex >= 0 && selectedIndex < weekCount;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cash flow',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Monthly income & expenses',
                      style: TextStyle(
                        color: secondaryColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.bar_chart_rounded,
                  color: green,
                  size: 26,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Income and Expense summary

          Row(
            children: [
              Expanded(
                child: buildMetric(
                  title: 'Income',
                  amount: report.totalIncome,
                  color: green,
                  icon: Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: buildMetric(
                  title: 'Expenses',
                  amount: report.totalExpenses,
                  color: expenseColor,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          // Chart legends

          Row(
            children: [
              buildLegend('Income', green),
              const SizedBox(width: 18),
              buildLegend('Expenses', expenseColor),
              const Spacer(),
              Text(
                'LKR',
                style: TextStyle(
                  fontSize: 11,
                  color: secondaryColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          // Modern grouped bar chart

          SizedBox(
            height: 240,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final barWidth = ((constraints.maxWidth - 48) / weekCount / 3.5)
                    .clamp(5.0, 18.0)
                    .toDouble();

                return BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,

                    alignment: BarChartAlignment.spaceAround,

                    borderData: FlBorderData(
                      show: false,
                    ),

                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: interval,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: Colors.grey.withValues(
                            alpha: 0.18,
                          ),
                          strokeWidth: 1,
                          dashArray: [5, 5],
                        );
                      },
                    ),

                    // Touch interaction

                    barTouchData: BarTouchData(
                      enabled: true,
                      touchCallback: (event, response) {
                        if (event is FlTapUpEvent) {
                          setState(() {
                            selectedIndex =
                                response?.spot?.touchedBarGroupIndex ?? -1;
                          });
                        }
                      },
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (group) {
                          return isDark
                              ? const Color(0xFF354438)
                              : const Color(0xFF26352B);
                        },
                        getTooltipItem: (
                          group,
                          groupIndex,
                          rod,
                          rodIndex,
                        ) {
                          final label = rodIndex == 0 ? 'Income' : 'Expenses';

                          return BarTooltipItem(
                            '$label\n'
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

                    // Chart labels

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
                          reservedSize: 42,
                          interval: interval,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              NumberFormat.compact().format(value),
                              style: TextStyle(
                                color: secondaryColor,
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
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();

                            if (index < 0 || index >= weekCount) {
                              return const SizedBox();
                            }

                            return Padding(
                              padding: const EdgeInsets.only(
                                top: 10,
                              ),
                              child: Text(
                                'W${index + 1}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: selectedIndex == index
                                      ? green
                                      : secondaryColor,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    // Weekly bar groups

                    barGroups: List.generate(
                      weekCount,
                      (index) {
                        final selected =
                            selectedIndex == index || selectedIndex == -1;

                        return BarChartGroupData(
                          x: index,
                          barsSpace: 5,
                          barRods: [
                            createBar(
                              value: incomes[index],
                              color: green,
                              width: barWidth,
                              selected: selected,
                            ),
                            createBar(
                              value: expenses[index],
                              color: expenseColor,
                              width: barWidth,
                              selected: selected,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                );
              },
            ),
          ),

          const SizedBox(height: 18),

          // Week selection buttons

          Row(
            children: List.generate(
              weekCount,
              (index) {
                final selected = selectedIndex == index;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                    ),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedIndex = selected ? -1 : index;
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? green.withValues(alpha: 0.18)
                              : Colors.grey.withValues(
                                  alpha: 0.08,
                                ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? green : Colors.transparent,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'W${index + 1}',
                            style: TextStyle(
                              color: selected ? green : secondaryColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Selected week details

          if (hasSelection) ...[
            const SizedBox(height: 20),
            buildSelectedWeek(
              incomes[selectedIndex],
              expenses[selectedIndex],
              days,
            ),
          ],

          const SizedBox(height: 20),

          Divider(
            color: Colors.grey.withValues(alpha: 0.15),
          ),

          const SizedBox(height: 15),

          // Net cash flow

          buildNetCashFlow(report.balance),
        ],
      ),
    );
  }

  // Create modern gradient bars

  BarChartRodData createBar({
    required double value,
    required Color color,
    required double width,
    required bool selected,
  }) {
    return BarChartRodData(
      toY: value,
      width: width,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(6),
      ),
      gradient: LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          color.withValues(
            alpha: selected ? 0.45 : 0.15,
          ),
          color.withValues(
            alpha: selected ? 1.0 : 0.35,
          ),
        ],
      ),
    );
  }

  // Income and Expense card

  Widget buildMetric({
    required String title,
    required double amount,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 18,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Rs. ${money.format(amount)}',
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Chart legend

  Widget buildLegend(String title, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            color: secondaryColor,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  // Selected week details

  Widget buildSelectedWeek(
    double income,
    double expense,
    int days,
  ) {
    final startDay = selectedIndex * 7 + 1;

    final endDay = ((selectedIndex + 1) * 7).clamp(1, days).toInt();

    final month = DateFormat('MMM').format(widget.report.month);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$startDay - $endDay $month',
            style: TextStyle(
              color: secondaryColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: buildMetric(
                  title: 'Income',
                  amount: income,
                  color: green,
                  icon: Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: buildMetric(
                  title: 'Expenses',
                  amount: expense,
                  color: expenseColor,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Net cash flow card

  Widget buildNetCashFlow(double balance) {
    final color = balance >= 0 ? green : expenseColor;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              balance >= 0
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              color: color,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Net cash flow',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Income minus expenses',
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${balance >= 0 ? '+' : '-'}'
                'Rs. ${money.format(balance.abs())}',
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
