import 'package:flutter/material.dart';
import '../screens/add_income_screen.dart';
import '../wideget/themed_transaction_tab.dart';

class IncomesTab extends StatelessWidget {
  final VoidCallback? onNavigateBack;

  const IncomesTab({
    super.key,
    this.onNavigateBack,
  });

  @override
  Widget build(BuildContext context) {
    return ThemedTransactionTab(
      isIncome: true,
      onNavigateBack: onNavigateBack,
      onAddPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AddIncomeScreen(),
          ),
        );
      },
    );
  }
}
