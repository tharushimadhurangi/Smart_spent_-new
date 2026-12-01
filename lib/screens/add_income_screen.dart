import 'package:flutter/material.dart';
import 'themed_transaction_form_screen.dart';

class AddIncomeScreen extends StatelessWidget {
  const AddIncomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ThemedTransactionFormScreen(isIncome: true);
  }
}
