import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class CashFlowChart extends StatelessWidget {
  final List<String> labels;
  final List<double> incomeValues;
  final List<double> savingsValues;

  const CashFlowChart({
    super.key,
    required this.labels,
    required this.incomeValues,
    required this.savingsValues,
  });

  static const incomeColor = Color(0xFF65AD42);
  static const savingsColor = Color(0xFF3B82F6);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final money = NumberFormat('#,##0.00');
    final compact = NumberFormat.compact();

    final valid = labels.isNotEmpty &&
        labels.length == incomeValues.length &&
        labels.length == savingsValues.length &&
        incomeValues.every((v) => v.isFinite) &&
        savingsValues.every((v) => v.isFinite);

    final allValues = [
      0.0,
      ...incomeValues.where((v) => v.isFinite),
      ...savingsValues.where((v) => v.isFinite),
    ];

    final highest = allValues.reduce(
      (a, b) => a > b ? a : b,
    );

    final lowest = allValues.reduce(
      (a, b) => a < b ? a : b,
    );

    final maxY = highest > 0 ? highest * 1.2 : 100.0;
    final minY = lowest < 0 ? lowest * 1.2 : 0.0;

    final totalIncome = incomeValues.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    final totalSavings = savingsValues.fold<double>(
      0,
      (sum, value) => sum + value,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF202923) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.grey.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Income & Savings Trend',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Track your financial growth',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _legend('Income', incomeColor),
              const SizedBox(width: 24),
              _legend('Savings', savingsColor),
            ],
          ),
          const SizedBox(height: 24),
          if (!valid)
            const SizedBox(
              height: 200,
              child: Center(
                child: Text('No valid financial data available'),
              ),
            )
          else ...[
            SizedBox(
              height: 250,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: labels.length > 1 ? (labels.length - 1).toDouble() : 1,
                  minY: minY,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: (maxY - minY) / 4,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: Colors.grey.withValues(alpha: 0.15),
                        strokeWidth: 1,
                        dashArray: [5, 5],
                      );
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        interval: (maxY - minY) / 4,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            compact.format(value),
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 11,
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: labels.length > 8
                            ? (labels.length / 6).ceilToDouble()
                            : 1,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (value != index.toDouble() ||
                              index < 0 ||
                              index >= labels.length) {
                            return const SizedBox.shrink();
                          }

                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              labels[index],
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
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
                      getTooltipColor: (spot) {
                        return const Color(0xFF24492F);
                      },
                      getTooltipItems: (spots) {
                        return spots.map((spot) {
                          final name =
                              spot.barIndex == 0 ? 'Income' : 'Savings';

                          return LineTooltipItem(
                            '$name\nRs. ${money.format(spot.y)}',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  lineBarsData: [
                    _buildLine(incomeValues, incomeColor),
                    _buildLine(savingsValues, savingsColor),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _summary(
                    'Total Income',
                    totalIncome,
                    incomeColor,
                    money,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _summary(
                    'Net Savings',
                    totalSavings,
                    savingsColor,
                    money,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  LineChartBarData _buildLine(
    List<double> values,
    Color color,
  ) {
    return LineChartBarData(
      spots: List.generate(
        values.length,
        (index) => FlSpot(
          index.toDouble(),
          values[index],
        ),
      ),
      isCurved: true,
      preventCurveOverShooting: true,
      color: color,
      barWidth: 3.5,
      isStrokeCapRound: true,
      dotData: FlDotData(show: values.length == 1),
      belowBarData: BarAreaData(
        show: true,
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

  Widget _legend(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }

  Widget _summary(
    String title,
    double amount,
    Color color,
    NumberFormat money,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              'Rs. ${money.format(amount)}',
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
