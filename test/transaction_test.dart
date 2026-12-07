import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_spent_new/models/bank_account_model.dart';
import 'package:smart_spent_new/models/category_model.dart';
import 'package:smart_spent_new/models/transaction_model.dart';
import 'package:smart_spent_new/providers/transaction_provider.dart';
import 'package:smart_spent_new/services/transaction_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Transaction Calculation & Management Tests', () {
    test('Real user starts cleanly with zero balance and no dummy data',
        () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(provider.transactions, isEmpty);
      expect(provider.totalIncome, equals(0.0));
      expect(provider.totalExpenses, equals(0.0));
      expect(provider.availableBalance, equals(0.0));
    });

    test('Add Income increases Total Income and Available Balance', () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      final newIncome = TransactionItem(
        id: 'test_inc_1',
        title: 'Project Bonus',
        amount: 15000.0,
        type: TransactionType.income,
        categoryId: 'salary',
        date: DateTime.now(),
      );

      await provider.addTransaction(newIncome);

      expect(provider.totalIncome, equals(15000.0));
      expect(provider.availableBalance, equals(15000.0));
      expect(
        provider.incomeTransactions.any((t) => t.id == 'test_inc_1'),
        isTrue,
      );
    });

    test('Add Expense increases Total Expense and decreases Available Balance',
        () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      await provider.addTransaction(
        TransactionItem(
          id: 'test_inc_base',
          title: 'Salary',
          amount: 50000.0,
          type: TransactionType.income,
          categoryId: 'salary',
          date: DateTime.now(),
        ),
      );

      final newExpense = TransactionItem(
        id: 'test_exp_1',
        title: 'Restaurant Dinner',
        amount: 3500.0,
        type: TransactionType.expense,
        categoryId: 'food',
        date: DateTime.now(),
      );

      await provider.addTransaction(newExpense);

      expect(provider.totalExpenses, equals(3500.0));
      expect(provider.availableBalance, equals(46500.0));
      expect(
        provider.expenseTransactions.any((t) => t.id == 'test_exp_1'),
        isTrue,
      );
    });

    test('Edit Transaction updates amount and title correctly', () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      final original = TransactionItem(
        id: 'test_edit_1',
        title: 'Original Title',
        amount: 1200.0,
        type: TransactionType.expense,
        categoryId: 'food',
        date: DateTime.now(),
      );
      await provider.addTransaction(original);

      final updated = original.copyWith(
        title: 'Updated Title Test',
        amount: 9999.0,
      );

      await provider.updateTransaction(updated);

      final fetched = provider.getById('test_edit_1');
      expect(fetched?.title, equals('Updated Title Test'));
      expect(fetched?.amount, equals(9999.0));
    });

    test('Delete Transaction removes item and updates calculations', () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      final itemToDelete = TransactionItem(
        id: 'test_del_1',
        title: 'Delete Me',
        amount: 2500.0,
        type: TransactionType.expense,
        categoryId: 'bills',
        date: DateTime.now(),
      );
      await provider.addTransaction(itemToDelete);

      expect(provider.transactions.length, equals(1));
      await provider.deleteTransaction('test_del_1');

      expect(provider.transactions, isEmpty);
      expect(provider.getById('test_del_1'), isNull);
    });

    test('Storage isolates transactions by userId', () async {
      final txA = TransactionItem(
        id: 'u1_tx',
        userId: 'user_a',
        title: 'User A Income',
        amount: 20000.0,
        type: TransactionType.income,
        categoryId: 'salary',
        date: DateTime.now(),
      );
      await TransactionStorage.saveTransactions([txA], userId: 'user_a');

      final loadedA =
          await TransactionStorage.loadTransactions(userId: 'user_a');
      final loadedB =
          await TransactionStorage.loadTransactions(userId: 'user_b');

      expect(loadedA.length, equals(1));
      expect(loadedA.first.title, equals('User A Income'));
      expect(loadedB, isEmpty);
    });

    test('Categories resolve properly for Income and Expense', () {
      final incomeCat = TransactionCategory.getById('salary');
      expect(incomeCat.type, equals(TransactionType.income));
      expect(incomeCat.name, equals('Salary'));

      final businessCat = TransactionCategory.getById('business');
      expect(businessCat.type, equals(TransactionType.income));
      expect(businessCat.name, equals('Business'));

      final expenseCat = TransactionCategory.getById('shopping');
      expect(expenseCat.type, equals(TransactionType.expense));
      expect(expenseCat.name, equals('Shopping'));

      final entertainmentCat = TransactionCategory.getById('entertainment');
      expect(entertainmentCat.type, equals(TransactionType.expense));
      expect(entertainmentCat.name, equals('Entertainment'));
    });

    test(
        'Bank account opening balances + Add/Edit/Delete Income & Expense sync account & available balances accurately',
        () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      final boc = BankAccount(
        id: 'acc_boc',
        bankName: 'Bank of Ceylon',
        accountName: 'BOC Savings',
        accountType: 'Savings',
        initialBalance: 20000.0,
        createdAt: DateTime(2026, 12, 1),
      );
      final cash = BankAccount(
        id: 'acc_cash',
        bankName: 'Cash Wallet',
        accountName: 'Cash Wallet',
        accountType: 'Cash',
        initialBalance: 5000.0,
        createdAt: DateTime(2026, 12, 1),
      );

      await provider.addBankAccount(boc);
      await provider.addBankAccount(cash);

      // Opening total = 20,000 + 5,000 = 25,000
      expect(provider.currentBalanceFor(boc), equals(20000.0));
      expect(provider.currentBalanceFor(cash), equals(5000.0));
      expect(provider.availableBalance, equals(25000.0));

      // Add Income Rs 50,000 -> BOC becomes 70,000, Available = 75,000
      await provider.addTransaction(
        TransactionItem(
          id: 'tx_salary',
          title: 'Monthly Salary',
          amount: 50000.0,
          type: TransactionType.income,
          categoryId: 'salary',
          date: DateTime(2026, 12, 6),
          paymentMethod: boc.displayLabel,
        ),
      );
      expect(provider.currentBalanceFor(boc), equals(70000.0));
      expect(provider.availableBalance, equals(75000.0));

      // Add Expense Rs 2,000 -> BOC becomes 68,000, Available = 73,000
      final foodExpense = TransactionItem(
        id: 'tx_food',
        title: 'Food',
        amount: 2000.0,
        type: TransactionType.expense,
        categoryId: 'food',
        date: DateTime(2026, 12, 6),
        paymentMethod: boc.displayLabel,
      );
      await provider.addTransaction(foodExpense);
      expect(provider.currentBalanceFor(boc), equals(68000.0));
      expect(provider.availableBalance, equals(73000.0));

      // Edit Expense Rs 2,000 -> 2,500 -> BOC reduces only by difference (500) = 67,500
      await provider.updateTransaction(foodExpense.copyWith(amount: 2500.0));
      expect(provider.currentBalanceFor(boc), equals(67500.0));
      expect(provider.availableBalance, equals(72500.0));

      // Change Account BOC -> Cash Wallet -> BOC restores +2,500 (70,000), Cash becomes 2,500
      await provider.updateTransaction(
        foodExpense.copyWith(amount: 2500.0, paymentMethod: cash.displayLabel),
      );
      expect(provider.currentBalanceFor(boc), equals(70000.0));
      expect(provider.currentBalanceFor(cash), equals(2500.0));
      expect(provider.availableBalance, equals(72500.0));

      // Unlinked transaction affects Available Balance without touching accounts
      await provider.addTransaction(
        TransactionItem(
          id: 'tx_unlinked',
          title: 'Unassigned Tip',
          amount: 500.0,
          type: TransactionType.income,
          categoryId: 'other_income',
          date: DateTime(2026, 12, 6),
          paymentMethod: '',
        ),
      );
      expect(provider.currentBalanceFor(boc), equals(70000.0));
      expect(provider.currentBalanceFor(cash), equals(2500.0));
      expect(provider.availableBalance, equals(73000.0));

      // Delete Expense restores Cash Wallet back to 5,000
      await provider.deleteTransaction('tx_food');
      expect(provider.currentBalanceFor(cash), equals(5000.0));
      expect(provider.availableBalance, equals(75500.0));

      // Delete Income deducts 50,000 from BOC back to 20,000
      await provider.deleteTransaction('tx_salary');
      expect(provider.currentBalanceFor(boc), equals(20000.0));
      expect(provider.availableBalance, equals(25500.0));
    });

    test(
        'validateExpenseBalance blocks expenses when balance is 0 or insufficient',
        () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      // Balance is 0 -> cannot spend
      expect(
        provider.validateExpenseBalance(amount: 100.0, paymentMethod: ''),
        isNotNull,
      );

      final boc = BankAccount(
        id: 'acc_boc_val',
        bankName: 'Bank of Ceylon',
        accountName: 'BOC Savings',
        accountType: 'Savings',
        initialBalance: 0.0,
        createdAt: DateTime(2026, 12, 1),
      );
      final hnb = BankAccount(
        id: 'acc_hnb_val',
        bankName: 'HNB',
        accountName: 'HNB Savings',
        accountType: 'Savings',
        initialBalance: 5000.0,
        createdAt: DateTime(2026, 12, 1),
      );
      await provider.addBankAccount(boc);
      await provider.addBankAccount(hnb);

      // BOC balance is 0 -> blocked even though HNB has 5,000
      expect(
        provider.validateExpenseBalance(
          amount: 500.0,
          paymentMethod: boc.displayLabel,
        ),
        isNotNull,
      );

      // HNB balance is 5,000 -> 3,000 allowed, 6,000 blocked
      expect(
        provider.validateExpenseBalance(
          amount: 3000.0,
          paymentMethod: hnb.displayLabel,
        ),
        isNull,
      );
      expect(
        provider.validateExpenseBalance(
          amount: 6000.0,
          paymentMethod: hnb.displayLabel,
        ),
        isNotNull,
      );

      // After spending 3,000 on HNB (2,000 left), editing that 3,000 tx up to 5,000 is allowed, 5,500 is blocked
      final hnbExpense = TransactionItem(
        id: 'tx_hnb_exp',
        title: 'Groceries',
        amount: 3000.0,
        type: TransactionType.expense,
        categoryId: 'food',
        date: DateTime(2026, 12, 6),
        paymentMethod: hnb.displayLabel,
      );
      await provider.addTransaction(hnbExpense);
      expect(
        provider.validateExpenseBalance(
          amount: 5000.0,
          paymentMethod: hnb.displayLabel,
          editingExisting: hnbExpense,
        ),
        isNull,
      );
      expect(
        provider.validateExpenseBalance(
          amount: 5500.0,
          paymentMethod: hnb.displayLabel,
          editingExisting: hnbExpense,
        ),
        isNotNull,
      );
    });
  });
}
