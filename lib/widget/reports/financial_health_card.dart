import 'package:flutter/material.dart';

import '../../models/report_model.dart';

class FinancialHealthCard extends StatelessWidget {
  final ReportData report;

  const FinancialHealthCard({
    super.key,
    required this.report,
  });

  int calculateScore() {
    if (report.totalIncome <= 0) return 0;

    final savingsScore = (report.savingsRate / 20).clamp(0.0, 1.0) * 40;

    final spendingScore =
        (1 - report.totalExpenses / report.totalIncome).clamp(0.0, 1.0) * 30;

    final totalBills = report.paidBills + report.unpaidBills;

    if (totalBills == 0) {
      return ((savingsScore + spendingScore) / 70 * 100).clamp(0, 100).round();
    }

    final billScore = report.paidBills / totalBills * 30;

    return (savingsScore + spendingScore + billScore).clamp(0, 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final score = calculateScore();

    final status = report.totalIncome <= 0
        ? 'Insufficient data'
        : score >= 80
            ? 'Excellent'
            : score >= 60
                ? 'Good'
                : score >= 40
                    ? 'Fair'
                    : 'Needs improvement';

    final color = score >= 60
        ? isDark
            ? const Color(0xFFB9F568)
            : const Color(0xFF31551C)
        : Colors.orange;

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
            'Financial health',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Estimated monthly financial performance',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 110,
                      height: 110,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        color: color,
                        backgroundColor: color.withValues(
                          alpha: 0.15,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          report.totalIncome > 0 ? '$score' : '—',
                          style: TextStyle(
                            fontSize: 32,
                            color: color,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text(
                          'out of 100',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status,
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Manage your spending, increase savings '
                      'and pay bills on time.',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
