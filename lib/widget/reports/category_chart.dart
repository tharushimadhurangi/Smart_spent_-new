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
  String? selectedCategory;

  static const Color green = Color(0xFF65AD42);
  static const Color darkGreen = Color(0xFF24492F);

  final money = NumberFormat('#,##0.00', 'en_US');

  final colors = const [
    Color(0xFF65AD42),
    Color(0xFF82B6FF),
    Color(0xFFEACB75),
    Color(0xFFC7A4F8),
    Color(0xFFFCA5A5),
    Color(0xFF60D5C2),
    Color(0xFFF59E42),
    Color(0xFF818CF8),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
    Color(0xFF94A3B8),
    Color(0xFF477A3C),
  ];

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get cardColor => isDark ? const Color(0xFF202C24) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  Color get mutedColor => isDark ? Colors.white60 : Colors.black54;

  Color get accentColor => isDark ? const Color(0xFFB9F568) : darkGreen;

  @override
  void didUpdateWidget(covariant CategoryChart oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.report.month.year != widget.report.month.year ||
        oldWidget.report.month.month != widget.report.month.month) {
      selectedCategory = null;
    }
  }

  // Format category names
  String categoryName(String category) {
    final name = category.trim().replaceAll('_', ' ');

    if (name.isEmpty) {
      return 'Other';
    }

    return name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map(
          (word) => word[0].toUpperCase() + word.substring(1),
        )
        .join(' ');
  }

  // Calculate expense category totals
  Map<String, double> calculateCategoryTotals() {
    final Map<String, double> totals = {};

    for (final item in widget.report.transactions) {
      // Only expense transactions
      if (!item.isExpense) {
        continue;
      }

      // Only selected report month
      if (item.date.year != widget.report.month.year ||
          item.date.month != widget.report.month.month) {
        continue;
      }

      // Ignore invalid amounts
      if (!item.amount.isFinite || item.amount <= 0) {
        continue;
      }

      final category = categoryName(item.category);

      totals[category] = (totals[category] ?? 0) + item.amount;
    }

    return totals;
  }

  // Category icons
  IconData categoryIcon(String category) {
    final name = category.toLowerCase();

    if (name.contains('food') || name.contains('restaurant')) {
      return Icons.restaurant_rounded;
    }

    if (name.contains('transport') ||
        name.contains('travel') ||
        name.contains('fuel')) {
      return Icons.directions_car_rounded;
    }

    if (name.contains('shopping') || name.contains('clothing')) {
      return Icons.shopping_bag_outlined;
    }

    if (name.contains('bill') || name.contains('utility')) {
      return Icons.receipt_long_rounded;
    }

    if (name.contains('health') || name.contains('medical')) {
      return Icons.medical_services_outlined;
    }

    if (name.contains('education')) {
      return Icons.school_outlined;
    }

    if (name.contains('entertainment')) {
      return Icons.movie_outlined;
    }

    if (name.contains('drink')) {
      return Icons.local_cafe_outlined;
    }

    if (name.contains('home') || name.contains('rent')) {
      return Icons.home_outlined;
    }

    if (name.contains('gift')) {
      return Icons.card_giftcard_rounded;
    }

    return Icons.category_outlined;
  }

  // Stable category colors
  Color categoryColor(String category) {
    final name = category.toLowerCase();

    if (name.contains('food')) {
      return const Color(0xFF65AD42);
    }

    if (name.contains('shopping')) {
      return const Color(0xFF82B6FF);
    }

    if (name.contains('transport') || name.contains('travel')) {
      return const Color(0xFFEACB75);
    }

    if (name.contains('bill')) {
      return const Color(0xFFC7A4F8);
    }

    if (name.contains('health')) {
      return const Color(0xFFFCA5A5);
    }

    if (name.contains('education')) {
      return const Color(0xFF60D5C2);
    }

    if (name.contains('entertainment')) {
      return const Color(0xFF818CF8);
    }

    if (name.contains('drink')) {
      return const Color(0xFFF59E42);
    }

    if (name.contains('other')) {
      return const Color(0xFF94A3B8);
    }

    final hash = name.codeUnits.fold<int>(
      0,
      (value, unit) => (value * 31 + unit) % 1000003,
    );

    return colors[hash % colors.length];
  }

  void selectCategory(String category) {
    setState(() {
      selectedCategory = selectedCategory == category ? null : category;
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoryTotals = calculateCategoryTotals();

    final entries =
        categoryTotals.entries.where((entry) => entry.value > 0).toList()
          ..sort((a, b) {
            final comparison = b.value.compareTo(a.value);

            return comparison == 0 ? a.key.compareTo(b.key) : comparison;
          });

    final total = entries.fold<double>(
      0,
      (sum, item) => sum + item.value,
    );

    final selectedAmount = categoryTotals[selectedCategory];

    final hasSelection = selectedAmount != null;

    final displayAmount = selectedAmount ?? total;

    final displayPercentage = total > 0 ? displayAmount / total * 100 : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: green.withValues(alpha: 0.12),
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
          buildHeader(),
          const SizedBox(height: 24),
          if (total <= 0)
            buildEmptyState()
          else ...[
            buildPieChart(
              entries: entries,
              total: total,
              hasSelection: hasSelection,
              displayAmount: displayAmount,
              displayPercentage: displayPercentage,
            ),
            const SizedBox(height: 24),
            buildHighestSpending(
              entries.first,
              total,
            ),
            const SizedBox(height: 24),
            Text(
              'Expense Categories',
              style: TextStyle(
                color: textColor,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...entries.map(
              (entry) => buildCategoryItem(
                entry: entry,
                total: total,
              ),
            ),
            const SizedBox(height: 10),
            buildTotalCard(
              total,
              entries.length,
            ),
          ],
        ],
      ),
    );
  }

  // Chart header
  Widget buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: green.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.donut_large_rounded,
            color: accentColor,
            size: 26,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Spending Breakdown',
                style: TextStyle(
                  color: textColor,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Understand where your money goes',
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

  // Interactive donut pie chart
  Widget buildPieChart({
    required List<MapEntry<String, double>> entries,
    required double total,
    required bool hasSelection,
    required double displayAmount,
    required double displayPercentage,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final chartSize = constraints.maxWidth.clamp(0.0, 260.0).toDouble();

        final centerRadius = chartSize * 0.28;
        final sectionRadius = chartSize * 0.12;

        return Center(
          child: SizedBox(
            width: chartSize,
            height: chartSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    startDegreeOffset: -90,
                    centerSpaceRadius: centerRadius,
                    sectionsSpace: entries.length > 1 ? 3 : 0,
                    pieTouchData: PieTouchData(
                      enabled: true,
                      touchCallback: (event, response) {
                        if (event is! FlTapUpEvent) {
                          return;
                        }

                        final index =
                            response?.touchedSection?.touchedSectionIndex;

                        if (index == null ||
                            index < 0 ||
                            index >= entries.length) {
                          setState(() {
                            selectedCategory = null;
                          });

                          return;
                        }

                        selectCategory(entries[index].key);
                      },
                    ),
                    sections: List.generate(
                      entries.length,
                      (index) {
                        final entry = entries[index];

                        final selected = selectedCategory == entry.key;

                        final color = categoryColor(
                          entry.key,
                        );

                        return PieChartSectionData(
                          value: entry.value,
                          color: hasSelection && !selected
                              ? color.withValues(alpha: 0.45)
                              : color,
                          radius: selected ? sectionRadius + 8 : sectionRadius,
                          showTitle: false,
                        );
                      },
                    ),
                  ),
                  duration: const Duration(
                    milliseconds: 300,
                  ),
                  curve: Curves.easeInOut,
                ),
                IgnorePointer(
                  child: SizedBox(
                    width: centerRadius * 1.75,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          hasSelection ? selectedCategory! : 'Total Expenses',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Rs. ${money.format(displayAmount)}',
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${displayPercentage.toStringAsFixed(1)}%',
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Highest spending category
  Widget buildHighestSpending(
    MapEntry<String, double> entry,
    double total,
  ) {
    final percentage = entry.value / total * 100;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: green.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.trending_up_rounded,
              color: accentColor,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Highest Spending',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  entry.key,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rs. ${money.format(entry.value)}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${percentage.toStringAsFixed(1)}%',
            style: TextStyle(
              color: accentColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // Category list item
  Widget buildCategoryItem({
    required MapEntry<String, double> entry,
    required double total,
  }) {
    final color = categoryColor(entry.key);
    final percentage = entry.value / total;

    final selected = selectedCategory == entry.key;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            selectCategory(entry.key);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected
                  ? color.withValues(alpha: 0.12)
                  : color.withValues(alpha: 0.035),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected
                    ? color.withValues(alpha: 0.6)
                    : color.withValues(alpha: 0.10),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    categoryIcon(entry.key),
                    color: color,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              entry.key,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Rs. ${money.format(entry.value)}',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: percentage.clamp(0.0, 1.0).toDouble(),
                                minHeight: 7,
                                color: color,
                                backgroundColor: color.withValues(alpha: 0.12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${(percentage * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Total expense summary
  Widget buildTotalCard(
    double total,
    int categoryCount,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF24492F),
            Color(0xFF477A3C),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Color(0xFFCDE8BD),
                size: 22,
              ),
              SizedBox(width: 10),
              Text(
                'Total Spending',
                style: TextStyle(
                  color: Color(0xFFCDE8BD),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Rs. ${money.format(total)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Across $categoryCount expense categories',
            style: const TextStyle(
              color: Color(0xFFCDE8BD),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // Empty state
  Widget buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 40,
      ),
      child: Column(
        children: [
          Container(
            width: 85,
            height: 85,
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.donut_large_rounded,
              color: green,
              size: 45,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No Expenses Recorded',
            style: TextStyle(
              color: textColor,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add expense transactions to view your '
            'category-wise spending breakdown.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedColor,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
