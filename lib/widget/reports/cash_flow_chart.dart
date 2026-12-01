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
  int selectedIndex = -1;

  static const green = Color(0xFF69B83B);
  static const lightGreen = Color(0xFFCDE8BD);

  final money = NumberFormat('#,##0.00');

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get cardColor => isDark ? const Color(0xFF202923) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  Color get mutedColor =>
      isDark ? const Color(0xFFA5B4A7) : const Color(0xFF899487);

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

    final daily = report.dailyTotals('expense');

    final List<double> values;
    final List<String> labels;

    if (selectedPeriod == 'Week') {
      values = List<double>.filled(7, 0.0);

      labels = [
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
        'Sun',
      ];

      for (final item in report.transactions) {
        if (item.isExpense &&
            item.date.year == report.month.year &&
            item.date.month == report.month.month) {
          values[item.date.weekday - 1] += item.amount;
        }
      }
    } else if (selectedPeriod == 'Month') {
      final weekCount = (daily.length / 7).ceil();

      values = List<double>.filled(weekCount, 0.0);

      labels = List.generate(
        weekCount,
        (index) => 'W${index + 1}',
      );

      for (int i = 0; i < daily.length; i++) {
        values[i ~/ 7] += daily[i];
      }
    } else {
      values = daily;

      labels = List.generate(
        daily.length,
        (index) => '${index + 1}',
      );
    }

    double highest = 0.0;

    for (final value in values) {
      if (value > highest) {
        highest = value;
      }
    }

    final maxY = highest == 0 ? 1000.0 : highest * 1.20;

    final total = values.fold<double>(
      0.0,
      (total, value) => total + value,
    );

    final hasSelection = selectedIndex >= 0 && selectedIndex < values.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: green.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.025,
            ),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header

          Row(
            children: [
              Expanded(
                child: Text(
                  'Spending insights',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              Icon(
                Icons.insights_rounded,
                color: green,
                size: 25,
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Period selection

          buildPeriodSelector(),

          const SizedBox(height: 24),

          Text(
            'Total expenses',
            style: TextStyle(
              color: mutedColor,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Rs. ${money.format(total)}',
            style: TextStyle(
              color: textColor,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: green,
                size: 17,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  selectedPeriod == 'Week'
                      ? 'Spending by weekday'
                      : selectedPeriod == 'Month'
                          ? 'Weekly spending overview'
                          : 'Daily spending overview',
                  style: const TextStyle(
                    color: green,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 30),

          // Modern Bar Chart

          SizedBox(
            height: 210,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final barWidth = (constraints.maxWidth / values.length * 0.65)
                    .clamp(3.0, 34.0)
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
                      show: false,
                    ),

                    // Axis titles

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
                          reservedSize: 32,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();

                            if (index < 0 || index >= labels.length) {
                              return const SizedBox();
                            }

                            if (selectedPeriod == 'Day' &&
                                index % 5 != 0 &&
                                index != labels.length - 1) {
                              return const SizedBox();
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

                    // Interactive tooltips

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
                        getTooltipColor: (_) => const Color(0xFF263D29),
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
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),

                    // Rounded green bars

                    barGroups: List.generate(
                      values.length,
                      (index) {
                        final value = values[index];

                        final isSelected = selectedIndex == index;

                        final isHighest = value == highest && highest > 0;

                        final color =
                            isSelected || isHighest ? green : lightGreen;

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
                                    alpha: 0.55,
                                  ),
                                  color,
                                ],
                              ),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: maxY,
                                color: green.withValues(
                                  alpha: 0.045,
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
                );
              },
            ),
          ),

          if (hasSelection) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: green.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    labels[selectedIndex],
                    style: TextStyle(color: textColor),
                  ),
                  Text(
                    'Rs. ${money.format(values[selectedIndex])}',
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),

          Divider(
            color: green.withValues(alpha: 0.12),
          ),

          const SizedBox(height: 16),

          // Income and expenses summary

          Row(
            children: [
              Expanded(
                child: buildSummary(
                  title: 'Income',
                  amount: report.totalIncome,
                  icon: Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: buildSummary(
                  title: 'Expenses',
                  amount: report.totalExpenses,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ========================================
  // PERIOD SELECTOR
  // ========================================

  Widget buildPeriodSelector() {
    final periods = ['Day', 'Week', 'Month'];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: periods.map((period) {
          final isSelected = selectedPeriod == period;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedPeriod = period;
                  selectedIndex = -1;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? green : Colors.transparent,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Center(
                  child: Text(
                    period,
                    style: TextStyle(
                      color: isSelected ? Colors.white : mutedColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ========================================
  // SUMMARY CARD
  // ========================================

  Widget buildSummary({
    required String title,
    required double amount,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: green,
              size: 18,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              color: mutedColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Rs. ${money.format(amount)}',
              style: TextStyle(
                color: textColor,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
