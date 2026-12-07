import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_spent_new/home_page.dart';
import 'package:smart_spent_new/models/bank_account_model.dart';
import 'package:smart_spent_new/models/category_model.dart';
import 'package:smart_spent_new/models/transaction_model.dart';
import 'package:smart_spent_new/providers/transaction_provider.dart';
import 'package:smart_spent_new/screens/add_expense_screen.dart';
import 'package:smart_spent_new/screens/add_income_screen.dart';
import 'package:smart_spent_new/screens/bank_accounts_screen.dart';
import 'package:smart_spent_new/screens/edit_transaction_screen.dart';
import 'package:smart_spent_new/screens/transaction_history_screen.dart';
import 'package:smart_spent_new/tabs/bills_tab.dart';
import 'package:smart_spent_new/tabs/expenses_tab.dart';
import 'package:smart_spent_new/tabs/incomes_tab.dart';
import 'package:smart_spent_new/tabs/transactions_tab.dart';
import 'package:smart_spent_new/theme/app_theme.dart';
import 'package:smart_spent_new/wideget/custom_bottom_nav.dart';
import 'package:smart_spent_new/wideget/smart_spend_drawer.dart';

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

  testWidgets(
      'HomePage renders 5-item BottomNav, summaries, global balance toggle, and full Drawer',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await tester.pumpWidget(
      _buildTestApp(const HomePage(), transactionProvider: provider),
    );
    await tester.pumpAndSettle();

    // 4 Bottom Navigation items
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    expect(find.text('Goals'), findsOneWidget);
    expect(find.text('More'), findsNothing);

    // Dashboard summaries, updated caption, & blurred balance default
    expect(find.text('Total Available Balance'), findsOneWidget);
    expect(find.text('Tap eye icon to reveal'), findsOneWidget);
    expect(find.text('Manage money, bills & goals smartly'), findsOneWidget);
    expect(find.text('Monthly Financial Summary'), findsNothing);
    expect(find.text('Quick Actions'), findsNothing);
    expect(find.text('Upcoming Bills'), findsOneWidget);
    expect(find.text('Savings Goals'), findsOneWidget);

    // Bank Account card carousel shows Main Balance Card first and swipes to added account cards
    await provider.addBankAccount(
      BankAccount(
        id: 'acc_dash',
        bankName: 'Bank of Ceylon',
        accountName: 'BOC Savings',
        accountType: 'Savings',
        initialBalance: 20000,
        createdAt: DateTime(2026, 12, 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Total Available Balance'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-350, 0));
    await tester.pumpAndSettle();
    expect(find.text('BOC Savings'), findsOneWidget);
    expect(find.text('Bank of Ceylon'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(350, 0));
    await tester.pumpAndSettle();

    // Toggle global balance visibility on Dashboard
    expect(provider.isBalanceVisible, isFalse);
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(provider.isBalanceVisible, isTrue);

    // Open Side Drawer & check sections
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('View Profile'), findsOneWidget);
    expect(find.text('Bank Accounts'), findsOneWidget);
    expect(find.text('Analytics & Reports'), findsOneWidget);
    expect(find.text('Financial Management'), findsNothing);
    expect(find.text('Additional Features'), findsNothing);
    expect(find.text('Export Reports (PDF/CSV)'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SmartSpendDrawer),
        matching: find.text('Categories'),
      ),
      findsNothing,
    );

    // Scroll drawer down to verify Additional Features & Logout
    await tester.scrollUntilVisible(
      find.text('Logout'),
      200,
      scrollable: find.descendant(
        of: find.byType(SmartSpendDrawer),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Warranties'), findsOneWidget);
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets(
      'Bottom Navigation switches across Transactions (Income/Expenses), Bills, Goals',
      (WidgetTester tester) async {
    await tester.pumpWidget(_buildTestApp(const HomePage()));
    await tester.pumpAndSettle();

    // Switch to Transactions (defaults to Income, no All / Net Cashflow)
    await tester.tap(
      find.descendant(
        of: find.byType(CustomBottomNav),
        matching: find.text('Transactions'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(IncomesTab), findsOneWidget);
    expect(find.byType(ExpensesTab), findsNothing);
    expect(find.text('Net Cashflow'), findsNothing);
    expect(find.text('Total Income'), findsWidgets);

    // Explicitly tap Income pill
    await tester.tap(
      find
          .descendant(
            of: find.byType(TransactionsTab),
            matching: find.text('Income'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Total Income'), findsWidgets);

    // Switch segment to Expenses
    await tester.tap(
      find
          .descendant(
            of: find.byType(TransactionsTab),
            matching: find.text('Expenses'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Total Expenses'), findsOneWidget);

    // Switch to Bills, add an upcoming bill, and confirm Home displays it
    await tester.tap(
      find.descendant(
        of: find.byType(CustomBottomNav),
        matching: find.text('Bills'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bills Management'), findsOneWidget);

    await tester.tap(find.text('Add Bill').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Internet Fiber');
    await tester.enterText(find.byType(TextFormField).at(1), '4500');
    await tester.ensureVisible(find.text('Save Bill'));
    await tester.tap(find.text('Save Bill'));
    await tester.pumpAndSettle();

    // Switch to Goals
    await tester.tap(
      find.descendant(
        of: find.byType(CustomBottomNav),
        matching: find.text('Goals'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('My Goals'), findsOneWidget);

    // Return to Home and verify Upcoming Bills summary updates without Upcoming Bills Due card
    await tester.tap(
      find.descendant(
        of: find.byType(CustomBottomNav),
        matching: find.text('Home'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Upcoming Bills Due'), findsNothing);
    expect(find.textContaining('Internet Fiber'), findsWidgets);
  });

  testWidgets(
      'AddIncomeScreen renders Rs amount, categories, keypad, and Select Bank Account',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await provider.addBankAccount(
      BankAccount(
        id: 'acc_1',
        bankName: 'Sampath Bank',
        accountName: 'Main Savings',
        accountType: 'Savings',
        initialBalance: 15000,
        createdAt: DateTime(2026, 5, 1),
      ),
    );

    await tester.pumpWidget(
      _buildTestApp(const AddIncomeScreen(), transactionProvider: provider),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Income'), findsOneWidget);
    expect(find.text('Rs '), findsOneWidget);
    expect(find.text('Rs 500'), findsNothing);
    expect(find.text('Rs 1000'), findsNothing);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Select Bank Account'), findsOneWidget);
    expect(find.text('Add Account'), findsNothing);
    expect(find.text('No Account'), findsNothing);
    expect(find.text('Cash Wallet'), findsNothing);
    expect(find.text('Add Bank Account'), findsOneWidget);
    expect(find.text('Main Savings'), findsOneWidget);
    expect(find.text('Sampath Bank • Savings'), findsOneWidget);
    expect(find.text('Save Income'), findsOneWidget);
  });

  testWidgets('AddExpenseScreen saves expense with user-added bank account',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await provider.addBankAccount(
      BankAccount(
        id: 'acc_2',
        bankName: 'Commercial Bank',
        accountName: 'Daily Wallet',
        accountType: 'Current',
        initialBalance: 10000,
        createdAt: DateTime(2026, 5, 1),
      ),
    );

    await tester.pumpWidget(
      _buildTestApp(const AddExpenseScreen(), transactionProvider: provider),
    );
    await tester.pumpAndSettle();

    expect(find.text('Add Expense'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '50.75');
    await tester.pump();

    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Lunch at Cafe',
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Daily Wallet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daily Wallet'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    expect(provider.expenseTransactions.length, 1);
    expect(provider.expenseTransactions.first.title, 'Lunch at Cafe');
    expect(provider.expenseTransactions.first.amount, 50.75);
    expect(
      provider.expenseTransactions.first.formattedAmount,
      '- LKR 50.75',
    );
    expect(
      provider.expenseTransactions.first.paymentMethod,
      'Commercial Bank • Daily Wallet',
    );
  });

  testWidgets(
      'EditTransactionScreen shows Select Bank Account and updates transaction',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await provider.addBankAccount(
      BankAccount(
        id: 'acc_hnb',
        bankName: 'HNB',
        accountName: 'Salary Account',
        accountType: 'Savings',
        initialBalance: 0,
        createdAt: DateTime(2026, 5, 1),
      ),
    );
    await provider.addBankAccount(
      BankAccount(
        id: 'acc_sampath',
        bankName: 'Sampath Bank',
        accountName: 'Savings',
        accountType: 'Savings',
        initialBalance: 0,
        createdAt: DateTime(2026, 5, 1),
      ),
    );

    final tx = TransactionItem(
      id: 'tx_1',
      title: 'Monthly Salary',
      amount: 50000,
      type: TransactionType.income,
      categoryId: 'salary',
      date: DateTime(2026, 5, 1),
      paymentMethod: 'Sampath Bank • Savings',
      createdAt: DateTime(2026, 5, 1),
    );
    await provider.addTransaction(tx);

    await tester.pumpWidget(
      _buildTestApp(
        EditTransactionScreen(transaction: tx),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Income'), findsOneWidget);
    expect(find.text('Select Bank Account'), findsOneWidget);
    await tester.ensureVisible(find.text('Salary Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salary Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(provider.transactions.first.paymentMethod, 'HNB • Salary Account');
  });

  testWidgets('TransactionHistoryScreen filters by bank account and type',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await provider.addTransaction(
      TransactionItem(
        id: 'tx_a',
        title: 'Freelance Design',
        amount: 25000,
        type: TransactionType.income,
        categoryId: 'freelance',
        date: DateTime(2026, 5, 2),
        paymentMethod: 'Bank of Ceylon • Freelance',
        createdAt: DateTime(2026, 5, 2),
      ),
    );
    await provider.addTransaction(
      TransactionItem(
        id: 'tx_b',
        title: 'Groceries',
        amount: 3500,
        type: TransactionType.expense,
        categoryId: 'food',
        date: DateTime(2026, 5, 3),
        paymentMethod: 'Sampath Bank • Main',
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

    expect(find.text('All Dates'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('This Week'), findsOneWidget);
    expect(find.text('This Month'), findsOneWidget);
    expect(find.text('Pick Date'), findsNothing);
    expect(find.text('All Categories'), findsNothing);
    expect(find.text('All Accounts'), findsNothing);

    expect(find.text('Freelance Design'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);

    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();

    expect(find.text('Freelance Design'), findsNothing);
    expect(find.text('Groceries'), findsOneWidget);
  });

  testWidgets(
      'BankAccountsScreen adds new bank account with details and syncs visibility toggle',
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
    expect(find.text('No bank accounts added yet'), findsOneWidget);

    await tester.tap(find.text('Add New Bank Account'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'NSB');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Personal Savings',
    );
    await tester.tap(find.text('Current'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), '25000');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Account'));
    await tester.tap(find.text('Save Account'));
    await tester.pumpAndSettle();

    expect(provider.bankAccounts.length, 1);
    expect(find.text('Personal Savings'), findsOneWidget);
    // Balance hidden initially -> reveals on eye tap
    expect(find.text('Rs ••••••••'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pumpAndSettle();
    expect(provider.isBalanceVisible, isTrue);

    await tester.pumpWidget(
      _buildTestApp(
        const AddIncomeScreen(),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Personal Savings'));
    expect(find.text('Personal Savings'), findsOneWidget);
    expect(find.text('NSB • Current'), findsOneWidget);
  });

  testWidgets(
      'Tapping + Add Category in Income screen opens CategoriesScreen and returns new category',
      (WidgetTester tester) async {
    final provider = TransactionProvider();
    await tester.pumpWidget(
      _buildTestApp(
        const AddIncomeScreen(),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add Category'));
    await tester.tap(find.text('Add Category'));
    await tester.pumpAndSettle();

    expect(find.text('Categories'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Rental Income');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Rental Income'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Rental Income'), findsOneWidget);
    await tester.tap(find.text('Rental Income'));
    await tester.pumpAndSettle();

    expect(find.text('Add Income'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Rental Income'),
      150,
      scrollable: find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Rental Income'), findsOneWidget);
  });

  testWidgets(
      'BillsTab Mark as Paid deducts bill amount from selected Bank Account and Available Balance',
      (WidgetTester tester) async {
    final provider = TransactionProvider(listenToAuth: false);
    await tester.pump(const Duration(milliseconds: 50));

    final boc = BankAccount(
      id: 'acc_boc_bill',
      bankName: 'Bank of Ceylon',
      accountName: 'BOC Savings',
      accountType: 'Savings',
      initialBalance: 50000.0,
      createdAt: DateTime(2026, 12, 1),
    );
    await provider.addBankAccount(boc);
    expect(provider.availableBalance, equals(50000.0));

    await tester.pumpWidget(
      _buildTestApp(
        const BillsTab(),
        transactionProvider: provider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Bill').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'CEB Electricity');
    await tester.enterText(find.byType(TextFormField).at(1), '4500');
    await tester.ensureVisible(find.text('Save Bill'));
    await tester.tap(find.text('Save Bill'));
    await tester.pumpAndSettle();

    expect(find.text('CEB Electricity'), findsOneWidget);

    await tester.ensureVisible(find.text('Mark as Paid'));
    await tester.tap(find.text('Mark as Paid'));
    await tester.pumpAndSettle();

    expect(find.text('Confirm Payment'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(provider.totalExpenses, equals(4500.0));
    expect(provider.currentBalanceFor(boc), equals(45500.0));
    expect(provider.availableBalance, equals(45500.0));
    expect(
      provider.expenseTransactions.any((t) => t.title == 'CEB Electricity'),
      isTrue,
    );
  });

  testWidgets(
      'AddExpenseScreen blocks saving when balance is 0 and enforces account balance limit',
      (WidgetTester tester) async {
    final provider = TransactionProvider(listenToAuth: false);
    await tester.pump(const Duration(milliseconds: 50));

    await tester.pumpWidget(
      _buildTestApp(const AddExpenseScreen(), transactionProvider: provider),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Balance is Rs 0.00 — Add balance to spend'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextFormField).first, '500');
    await tester.enterText(find.byType(TextFormField).at(1), 'Coffee');
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    expect(provider.expenseTransactions, isEmpty);
    expect(find.textContaining('Add income or account balance'), findsOneWidget);
  });
}
