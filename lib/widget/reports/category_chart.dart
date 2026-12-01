import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../models/report_model.dart';

class CategoryChart extends StatefulWidget {
  final ReportData report;

  const CategoryChart({
    super.key,
    required this.report,
  });

  @override
  State<CategoryChart> createState() => _CategoryChartState();
}

class _CategoryChartState extends State<CategoryChart> {
  int selectedIndex = -1;

  final money = NumberFormat('#,##0.00');

  final colors = const [
    Color(0xFFB9F568),
    Color(0xFF82B6FF),
    Color(0xFFEACB75),
    Color(0xFFC7A4F8),
    Color(0xFFFCA5A5),
    Color(0xFF60D5C2),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Map<String, double> categoryTotals = {};

    for (final item in widget.report.transactions) {
      if (!item.isIncome) {
        final category = item.category;

        categoryTotals[category] =
            (categoryTotals[category] ?? 0) + item.amount.abs();
      }
    }

    final entries = categoryTotals.entries
        .where((entry) => entry.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final total = entries.fold<double>(
      0,
      (sum, item) => sum + item.value,
    );

    final hasSelection = selectedIndex >= 0 && selectedIndex < entries.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF202923) : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Spending breakdown',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Where your money goes',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 25),
          if (total == 0)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text('No expenses recorded'),
              ),
            )
          else ...[
            SizedBox(
              height: 230,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      centerSpaceRadius: 70,
                      sectionsSpace: 4,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          setState(() {
                            selectedIndex = event.isInterestedForInteractions
                                ? response
                                        ?.touchedSection?.touchedSectionIndex ??
                                    -1
                                : -1;
                          });
                        },
                      ),
                      sections: List.generate(
                        entries.length,
                        (index) {
                          return PieChartSectionData(
                            value: entries[index].value,
                            color: colors[index % colors.length],
                            radius: selectedIndex == index ? 38 : 28,
                            showTitle: false,
                          );
                        },
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasSelection
                            ? entries[selectedIndex].key
                            : 'Total spent',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Rs. ${money.format(
                          hasSelection ? entries[selectedIndex].value : total,
                        )}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            ...List.generate(entries.length, (index) {
              final entry = entries[index];
              final color = colors[index % colors.length];
              final percentage = entry.value / total;

              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(entry.key),
                        ),
                        Text(
                          'Rs. ${money.format(entry.value)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${(percentage * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: percentage,
                        minHeight: 6,
                        color: color,
                        backgroundColor: color.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
