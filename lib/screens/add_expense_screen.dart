import 'package:flutter/material.dart';
import 'themed_transaction_form_screen.dart';

class AddExpenseScreen extends StatelessWidget {
  const AddExpenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ThemedTransactionFormScreen(isIncome: false);
  }
}
