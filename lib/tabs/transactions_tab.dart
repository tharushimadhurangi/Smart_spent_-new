import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../wideget/smart_spend_logo.dart';
import 'expenses_tab.dart';
import 'incomes_tab.dart';

/// Unified Transactions module tab for the Bottom Navigation Bar.
/// Connects Income and Expenses modules cleanly.
class TransactionsTab extends StatefulWidget {
  final int initialSegment; // 0 = Income, 1 = Expenses
  final ValueNotifier<int>? segmentNotifier;

  const TransactionsTab({
    super.key,
    this.initialSegment = 0,
    this.segmentNotifier,
  });

  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  late int _segment;

  @override
  void initState() {
    super.initState();
    final initial = widget.segmentNotifier?.value ?? widget.initialSegment;
    _segment = initial == 1 ? 1 : 0;
    widget.segmentNotifier?.addListener(_onExternalSegmentChange);
  }

  void _onExternalSegmentChange() {
    final next = widget.segmentNotifier?.value;
    if (next == null) return;
    final normalized = next == 1 ? 1 : 0;
    if (normalized != _segment && mounted) {
      setState(() => _segment = normalized);
    }
  }

  @override
  void dispose() {
    widget.segmentNotifier?.removeListener(_onExternalSegmentChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mutedColor = SmartSpendThemeTokens.muted(context);
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);

    return Scaffold(
      backgroundColor: SmartSpendThemeTokens.pageBackground(context),
      body: Column(
        children: [
          // Top Segmented Switch: Income | Expenses
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  _buildSegmentPill(0, 'Income', AppColors.success, mutedColor),
                  _buildSegmentPill(1, 'Expenses', AppColors.error, mutedColor),
                ],
              ),
            ),
          ),

          Expanded(
            child: _segment == 1
                ? const ExpensesTab(showHeader: false)
                : const IncomesTab(showHeader: false),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentPill(
    int index,
    String label,
    Color activeColor,
    Color mutedColor,
  ) {
    final selected = _segment == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _segment = index);
          widget.segmentNotifier?.value = index;
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? activeColor.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? activeColor.withValues(alpha: 0.3)
                  : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? activeColor : mutedColor,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
