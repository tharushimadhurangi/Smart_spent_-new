import 'package:flutter/material.dart';
import '../screens/add_income_screen.dart';
import '../wideget/themed_transaction_tab.dart';

class IncomesTab extends StatelessWidget {
  final VoidCallback? onNavigateBack;
  final bool showHeader;

  const IncomesTab({
    super.key,
    this.onNavigateBack,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    return ThemedTransactionTab(
      isIncome: true,
      showHeader: showHeader,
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
