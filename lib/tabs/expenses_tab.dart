import 'package:flutter/material.dart';
import '../screens/add_expense_screen.dart';
import '../wideget/themed_transaction_tab.dart';

class ExpensesTab extends StatelessWidget {
  final VoidCallback? onNavigateBack;
  final bool showHeader;

  const ExpensesTab({
    super.key,
    this.onNavigateBack,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    return ThemedTransactionTab(
      isIncome: false,
      showHeader: showHeader,
      onNavigateBack: onNavigateBack,
      onAddPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AddExpenseScreen(),
          ),
        );
      },
    );
  }
}
