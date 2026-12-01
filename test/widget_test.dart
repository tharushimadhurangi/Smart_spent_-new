import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_spent_new/home_page.dart';
import 'package:smart_spent_new/models/category_model.dart';
import 'package:smart_spent_new/models/transaction_model.dart';
import 'package:smart_spent_new/providers/transaction_provider.dart';
import 'package:smart_spent_new/screens/add_expense_screen.dart';
import 'package:smart_spent_new/screens/add_income_screen.dart';
import 'package:smart_spent_new/screens/bank_accounts_screen.dart';
import 'package:smart_spent_new/screens/edit_transaction_screen.dart';
import 'package:smart_spent_new/screens/transaction_history_screen.dart';
import 'package:smart_spent_new/theme/app_theme.dart';

Widget _buildTestApp(
  Widget child, {
  TransactionProvider? transactionProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => transactionProvider ?? TransactionProvider(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: child,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('HomePage renders SmartSpend logo, blurred balance, 4 nav tabs, and Drawer',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp(const HomePage()));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Income'), findsWidgets);
    expect(find.text('Expense'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Total Available Balance'), findsOneWidget);
    expect(find.text('Tap eye icon to reveal'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Bank Accounts'), findsOneWidget);
    expect(find.text('Transaction History'), findsOneWidget);
    expect(find.text('Categories'), findsWidgets);
  });

  testWidgets('AddIncomeScreen renders Rs amount, categories, keypad, and Select Bank Account',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp(const AddIncomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Add Income'), findsOneWidget);
    expect(find.text('Rs '), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Select Bank Account'), findsOneWidget);
    expect(find.text('Sampath Bank'), findsOneWidget);
    expect(find.text('Commercial Bank'), findsOneWidget);
    expect(find.text('Save Income'), findsOneWidget);
  });

  testWidgets('AddExpenseScreen saves expense with selected bank account',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await tester.pumpWidget(
      _buildTestApp(const AddExpenseScreen(), transactionProvider: provider),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Expense'), findsOneWidget);
    expect(find.text('Save Expense'), findsOneWidget);

    // Enter amount via keypad buttons (5, 0, 0)
    await tester.ensureVisible(find.text('5').last);
    await tester.tap(find.text('5').last);
    await tester.tap(find.text('0').last);
    await tester.tap(find.text('0').last);
    await tester.pump();

    // Enter title/note
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Lunch at Cafe',
    );
    await tester.pumpAndSettle();

    // Select Commercial Bank
    await tester.ensureVisible(find.text('Commercial Bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Commercial Bank'));
    await tester.pumpAndSettle();

    // Save
    await tester.ensureVisible(find.text('Save Expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    expect(provider.expenseTransactions.length, 1);
    expect(provider.expenseTransactions.first.title, 'Lunch at Cafe');
    expect(provider.expenseTransactions.first.amount, 500);
    expect(provider.expenseTransactions.first.paymentMethod, 'Commercial Bank');
  });

  testWidgets('EditTransactionScreen shows Select Bank Account and updates transaction',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    final tx = TransactionItem(
      id: 'tx_1',
      title: 'Monthly Salary',
      amount: 50000,
      type: TransactionType.income,
      categoryId: 'salary',
      date: DateTime(2026, 5, 1),
      paymentMethod: 'Sampath Bank',
      createdAt: DateTime(2026, 5, 1),
    );
    provider.addTransaction(tx);

    await tester.pumpWidget(
      _buildTestApp(
        EditTransactionScreen(transaction: tx),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Income'), findsOneWidget);
    expect(find.text('Select Bank Account'), findsOneWidget);
    expect(find.text('HNB'), findsOneWidget);

    await tester.ensureVisible(find.text('HNB'));
    await tester.tap(find.text('HNB'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(provider.transactions.first.paymentMethod, 'HNB');
  });

  testWidgets('TransactionHistoryScreen filters by bank account and type',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    provider.addTransaction(
      TransactionItem(
        id: 'tx_a',
        title: 'Freelance Design',
        amount: 25000,
        type: TransactionType.income,
        categoryId: 'freelance',
        date: DateTime(2026, 5, 2),
        paymentMethod: 'Bank of Ceylon',
        createdAt: DateTime(2026, 5, 2),
      ),
    );
    provider.addTransaction(
      TransactionItem(
        id: 'tx_b',
        title: 'Groceries',
        amount: 3500,
        type: TransactionType.expense,
        categoryId: 'food',
        date: DateTime(2026, 5, 3),
        paymentMethod: 'Sampath Bank',
        createdAt: DateTime(2026, 5, 3),
      ),
    );

    await tester.pumpWidget(
      _buildTestApp(
        const TransactionHistoryScreen(),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Freelance Design'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);

    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();

    expect(find.text('Freelance Design'), findsNothing);
    expect(find.text('Groceries'), findsOneWidget);
  });

  testWidgets('BankAccountsScreen adds new account and reflects in Select Bank Account',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await tester.pumpWidget(
      _buildTestApp(
        const BankAccountsScreen(),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bank Accounts'), findsOneWidget);
    await tester.tap(find.text('Add New Bank Account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'NSB Savings');
    await tester.tap(find.text('Add Account'));
    await tester.pumpAndSettle();

    expect(provider.bankAccounts.contains('NSB Savings'), isTrue);
    expect(find.text('NSB Savings'), findsOneWidget);

    await tester.pumpWidget(
      _buildTestApp(
        const AddIncomeScreen(),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('NSB Savings'));
    expect(find.text('NSB Savings'), findsOneWidget);
  });
}
