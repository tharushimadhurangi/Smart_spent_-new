import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../providers/bill_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../providers/transaction_provider.dart';

class BillsTab extends StatefulWidget {
  final ValueChanged<List<Map<String, dynamic>>>? onBillsUpdated;

  const BillsTab({super.key, this.onBillsUpdated});

  @override
  State<BillsTab> createState() => _BillsTabState();
}

class _BillsTabState extends State<BillsTab> {
  // ==========================================
  // GREEN COLOUR PALETTE
  // ==========================================

  static const green = Color(0xFF65AD42);
  static const darkGreen = Color(0xFF24492F);
  static const lightGreen = Color(0xFFCDE8BD);
  static const secondaryGreen = Color(0xFF477A3C);
  static const softGreen = Color(0xFFEAF5E3);
  static const red = Color(0xFFEF6464);
  static const orange = Color(0xFFD69B32);

  BillProvider get _provider => context.read<BillProvider>();

  List<Map<String, dynamic>> get bills => _provider.bills
      .map((bill) => <String, dynamic>{
            ...bill.toMap(),
            'dueDate': bill.dueDate,
            'paidDate': bill.paidDate,
            'paid': bill.isPaid,
            'paidAccount': bill.paymentMethod,
          })
      .toList();

  void _message(String message, {bool error = false}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: error ? red : darkGreen,
      content: Text(message),
    ));
  }

  final money = NumberFormat('#,##0.00');

  String selectedFilter = 'All';

  final categories = [
    'Electricity',
    'Water',
    'Internet',
    'Mobile',
    'Rent',
    'Insurance',
    'Loan',
    'Subscription',
    'Other',
  ];

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get backgroundColor =>
      isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF);

  Color get cardColor => isDark ? const Color(0xFF202C24) : Colors.white;

  Color get textColor => isDark ? Colors.white : const Color(0xFF243329);

  Color get mutedColor =>
      isDark ? const Color(0xFFABB9AD) : const Color(0xFF84927F);

  Color get iconBackground => isDark ? const Color(0xFF304332) : softGreen;

  // ==========================================
  // CALCULATIONS
  // ==========================================

  double get totalPaid =>
      bills.where((bill) => bill['paid'] == true).fold<double>(
            0,
            (total, bill) => total + (bill['amount'] as num).toDouble(),
          );

  double get totalUnpaid =>
      bills.where((bill) => bill['paid'] == false).fold<double>(
            0,
            (total, bill) => total + (bill['amount'] as num).toDouble(),
          );

  String getStatus(Map<String, dynamic> bill) {
    if (bill['paid'] == true) {
      return 'Paid';
    }

    final today = DateUtils.dateOnly(DateTime.now());

    final dueDate = DateUtils.dateOnly(
      bill['dueDate'] as DateTime,
    );

    if (dueDate.isBefore(today)) {
      return 'Overdue';
    }

    return 'Upcoming';
  }

  List<Map<String, dynamic>> get filteredBills {
    final result = bills.where((bill) {
      return selectedFilter == 'All' || getStatus(bill) == selectedFilter;
    }).toList();

    result.sort(
      (a, b) => (a['dueDate'] as DateTime).compareTo(b['dueDate'] as DateTime),
    );

    return result;
  }

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BillProvider>();
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              if (provider.isLoading || provider.isSaving)
                const LinearProgressIndicator(color: green),
              if (provider.error != null)
                Row(children: [
                  Expanded(
                      child: Text(provider.error!,
                          style: const TextStyle(color: red))),
                  TextButton(
                      onPressed: provider.refreshBills,
                      child: const Text('Retry')),
                ]),
              const SizedBox(height: 24),
              _summaryCard(),
              const SizedBox(height: 20),
              _statusCards(),
              const SizedBox(height: 24),
              _filterBar(),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your Bills',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ),
                  Text(
                    '${filteredBills.length} Bills',
                    style: TextStyle(
                      fontSize: 13,
                      color: mutedColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (provider.isLoading)
                const Center(child: CircularProgressIndicator(color: green))
              else if (filteredBills.isEmpty)
                _emptyState()
              else
                ...filteredBills.map(_billCard),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // HEADER
  // ==========================================

  Widget _header() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bills Management',
                style: TextStyle(
                  color: textColor,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Manage your upcoming payments',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: _provider.isSaving || !_provider.isLoggedIn
              ? null
              : () => _showBillForm(),
          icon: const Icon(Icons.add),
          label: const Text('Add Bill'),
          style: FilledButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // SUMMARY CARD
  // ==========================================

  Widget _summaryCard() {
    final total = totalPaid + totalUnpaid;

    final progress = total == 0 ? 0.0 : totalPaid / total;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [
            darkGreen,
            secondaryGreen,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Total Outstanding Bills',
                  style: TextStyle(
                    color: lightGreen,
                    fontSize: 14,
                  ),
                ),
              ),
              Icon(
                Icons.receipt_long_outlined,
                color: lightGreen,
                size: 28,
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Rs. ${money.format(totalUnpaid)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 24),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: progress,
              ),
              duration: const Duration(
                milliseconds: 500,
              ),
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  value: value,
                  minHeight: 9,
                  backgroundColor: Colors.white24,
                  color: lightGreen,
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(progress * 100).toStringAsFixed(0)}% paid',
            style: const TextStyle(
              color: lightGreen,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  'Paid Bills',
                  totalPaid,
                  lightGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _summaryItem(
                  'Unpaid Bills',
                  totalUnpaid,
                  const Color(0xFFFFD6D6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(
    String title,
    double amount,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Rs. ${money.format(amount)}',
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // STATUS CARDS
  // ==========================================

  Widget _statusCards() {
    return Row(
      children: [
        Expanded(
          child: _statusCard(
            'Upcoming',
            orange,
            Icons.schedule,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statusCard(
            'Overdue',
            red,
            Icons.warning_amber_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statusCard(
            'Paid',
            green,
            Icons.check_circle_outline,
          ),
        ),
      ],
    );
  }

  Widget _statusCard(
    String status,
    Color color,
    IconData icon,
  ) {
    final count = bills.where((bill) => getStatus(bill) == status).length;

    final selected = selectedFilter == status;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        setState(() {
          selectedFilter = status;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 18,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? green : Colors.transparent,
          ),
        ),
        child: Column(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              status,
              style: TextStyle(
                color: textColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // FILTER BAR
  // ==========================================

  Widget _filterBar() {
    final filters = [
      'All',
      'Upcoming',
      'Overdue',
      'Paid',
    ];

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: iconBackground,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: filters.map((filter) {
          final selected = selectedFilter == filter;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(
                  milliseconds: 200,
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 3,
                ),
                decoration: BoxDecoration(
                  color: selected ? green : Colors.transparent,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Center(
                  child: Text(
                    filter,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      color: selected ? Colors.white : textColor,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ==========================================
  // CATEGORY ICONS
  // ==========================================

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Electricity':
        return Icons.bolt;

      case 'Water':
        return Icons.water_drop_outlined;

      case 'Internet':
        return Icons.wifi;

      case 'Mobile':
        return Icons.phone_android;

      case 'Rent':
        return Icons.home_outlined;

      case 'Insurance':
        return Icons.shield_outlined;

      case 'Loan':
        return Icons.account_balance;

      case 'Subscription':
        return Icons.autorenew;

      default:
        return Icons.receipt_long;
    }
  }

  // ==========================================
  // BILL CARD
  // ==========================================

  Widget _billCard(Map<String, dynamic> bill) {
    final status = getStatus(bill);

    final statusColor = status == 'Paid'
        ? green
        : status == 'Overdue'
            ? red
            : orange;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? const Color(0xFF304332) : const Color(0xFFE7EFE2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  _categoryIcon(bill['category']),
                  color: green,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill['name'],
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Due: ${DateFormat('dd MMM yyyy').format(bill['dueDate'])}',
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                color: cardColor,
                icon: Icon(
                  Icons.more_vert,
                  color: mutedColor,
                ),
                onSelected: (value) {
                  if (value == 'unpay') {
                    _markAsUnpaid(bill);
                  }
                  if (value == 'edit') {
                    _showBillForm(existingBill: bill);
                  }

                  if (value == 'delete') {
                    _deleteBill(bill);
                  }
                },
                itemBuilder: (context) => [
                  if (bill['paid'] == true)
                    const PopupMenuItem(
                        value: 'unpay', child: Text('Undo recorded payment')),
                  PopupMenuItem(
                    enabled: bill['paid'] != true && !_provider.isSaving,
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          color: green,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Edit Bill',
                          style: TextStyle(
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: red,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Delete Bill',
                          style: TextStyle(color: red),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rs. ${money.format(bill['amount'])}',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (bill['repeat'] != 'Never') ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.repeat,
                  size: 16,
                  color: mutedColor,
                ),
                const SizedBox(width: 6),
                Text(
                  bill['repeat'],
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
          if (bill['reminder'] != 'None' && bill['paid'] == false) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 16,
                  color: mutedColor,
                ),
                const SizedBox(width: 6),
                Text(
                  'Reminder: ${bill['reminder']}',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
          if ((bill['notes'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              bill['notes'],
              style: TextStyle(
                color: mutedColor,
                fontSize: 13,
              ),
            ),
          ],
          if (bill['paid'] == true && bill['paidDate'] != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: green,
                  size: 17,
                ),
                const SizedBox(width: 6),
                Text(
                  bill['paidAccount'] != null &&
                          bill['paidAccount'].toString().isNotEmpty
                      ? 'Paid on ${DateFormat('dd MMM yyyy').format(bill['paidDate'])} • ${bill['paidAccount']}'
                      : 'Paid on ${DateFormat('dd MMM yyyy').format(bill['paidDate'])}',
                  style: const TextStyle(
                    color: green,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
          if (bill['paid'] == false) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _provider.isSaving ? null : () => _markAsPaid(bill),
                icon: const Icon(
                  Icons.check_circle_outline,
                ),
                label: const Text('Mark as Paid'),
                style: FilledButton.styleFrom(
                  backgroundColor: iconBackground,
                  foregroundColor: isDark ? lightGreen : secondaryGreen,
                  padding: const EdgeInsets.symmetric(
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // MARK AS PAID
  // ==========================================

  Future<void> _markAsPaid(
    Map<String, dynamic> bill,
  ) async {
    final provider = _provider;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final txProvider = context.read<TransactionProvider>();
    final accounts = txProvider.bankAccounts;
    final methods =
        <String>{'Cash', ...accounts.map((a) => a.displayLabel)}.toList();
    final expenseCategories = txProvider.categoriesFor(TransactionType.expense);
    if (expenseCategories.isEmpty) {
      _message('No expense categories available.', error: true);
      return;
    }
    String selectedAccount =
        accounts.isEmpty ? 'Cash' : accounts.first.displayLabel;
    String categoryId = expenseCategories.any((c) => c.id == 'bills')
        ? 'bills'
        : expenseCategories.first.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          backgroundColor: cardColor,
          title: const Text('Confirm Payment'),
          content: SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("${bill['name']} - Rs. ${money.format(bill['amount'])}"),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedAccount,
                isExpanded: true,
                decoration: _inputDecoration(
                    'Payment Method', Icons.account_balance_wallet),
                items: methods
                    .map((m) => DropdownMenuItem(
                        value: m,
                        child: Text(m, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    update(() => selectedAccount = v);
                  }
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                isExpanded: true,
                decoration: _inputDecoration(
                    'Expense Category', Icons.category_outlined),
                items: expenseCategories
                    .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    update(() => categoryId = v);
                  }
                },
              ),
            ],
          )),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirm')),
          ],
        ),
      ),
    );
    if (!mounted ||
        confirmed != true ||
        uid == null ||
        uid != FirebaseAuth.instance.currentUser?.uid) {
      return;
    }
    final current = provider.getBillById(bill['id'] as String);
    if (current == null || current.isPaid) {
      return;
    }
    if (current.amount != bill['amount']) {
      _message('Bill amount changed. Please confirm again.', error: true);
      return;
    }
    final matching = txProvider.bankAccounts
        .where((a) => a.displayLabel == selectedAccount)
        .toList();
    if (selectedAccount != 'Cash' && matching.length != 1) {
      _message('Select an available bank account.', error: true);
      return;
    }
    final balance = selectedAccount == 'Cash'
        ? txProvider.availableBalance
        : txProvider.currentBalanceFor(matching.single);
    if (current.amount > balance) {
      _message('Insufficient available balance.', error: true);
      return;
    }
    final ok = await provider.markAsPaid(current.id,
        paymentMethod: selectedAccount, expenseCategoryId: categoryId);
    if (ok && uid == FirebaseAuth.instance.currentUser?.uid) {
      await txProvider.addBillPaidNotification(
        billName: current.name,
        amount: current.amount,
        paymentMethod: selectedAccount,
      );
    }
    if (!mounted || uid != FirebaseAuth.instance.currentUser?.uid) {
      return;
    }
    _message(
        ok
            ? 'Bill payment recorded successfully'
            : provider.error ?? 'Payment failed',
        error: !ok);
  }

  Future<void> _markAsUnpaid(Map<String, dynamic> bill) async {
    final provider = _provider;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
              title: const Text('Undo recorded payment?'),
              content: const Text(
                  'This removes the linked automatic expense from SmartSpent. It does not refund a real bank payment.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Undo')),
              ],
            ));
    if (!mounted ||
        confirmed != true ||
        uid == null ||
        uid != FirebaseAuth.instance.currentUser?.uid) {
      return;
    }
    final ok = await provider.markAsUnpaid(bill['id'] as String);
    if (!mounted || uid != FirebaseAuth.instance.currentUser?.uid) {
      return;
    }
    _message(
        ok
            ? 'Payment record reversed'
            : provider.error ?? 'Unable to reverse payment',
        error: !ok);
  }

  // ==========================================
  // DELETE BILL
  // ==========================================

  Future<void> _deleteBill(
    Map<String, dynamic> bill,
  ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardColor,
        title: Text(
          'Delete Bill',
          style: TextStyle(color: textColor),
        ),
        content: Text(
          'Are you sure you want to delete ${bill['name']}?',
          style: TextStyle(color: textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: mutedColor),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: red),
            ),
          ),
        ],
      ),
    );

    if (!mounted ||
        confirmed != true ||
        uid == null ||
        uid != FirebaseAuth.instance.currentUser?.uid) {
      return;
    }

    final ok = await _provider.deleteBill(bill['id'] as String);
    if (!mounted) {
      return;
    }
    _message(
        ok ? 'Bill deleted successfully' : _provider.error ?? 'Delete failed',
        error: !ok);
  }

  // ==========================================
  // ADD AND EDIT BILL FORM
  // ==========================================

  Future<void> _showBillForm({
    Map<String, dynamic>? existingBill,
  }) async {
    final provider = _provider;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    bool saving = false;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(
      text: existingBill?['name'] ?? '',
    );

    final amountController = TextEditingController(
      text: existingBill?['amount']?.toString() ?? '',
    );

    final notesController = TextEditingController(
      text: existingBill?['notes'] ?? '',
    );

    String category = existingBill?['category'] ?? 'Electricity';

    String repeat = existingBill?['repeat'] ?? 'Never';

    String reminder = existingBill?['reminder'] ?? '3 days before';

    DateTime dueDate = existingBill?['dueDate'] ?? DateTime.now();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, modalSetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 22,
                right: 22,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: Container(
                          width: 45,
                          height: 5,
                          decoration: BoxDecoration(
                            color: mutedColor.withValues(
                              alpha: 0.4,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: iconBackground,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.receipt_long_outlined,
                              color: green,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              existingBill == null
                                  ? 'Add New Bill'
                                  : 'Edit Bill',
                              style: TextStyle(
                                color: textColor,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // BILL NAME

                      TextFormField(
                        controller: nameController,
                        style: TextStyle(
                          color: textColor,
                        ),
                        decoration: _inputDecoration(
                          'Bill Name',
                          Icons.receipt_long,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter bill name';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // CATEGORY

                      DropdownButtonFormField<String>(
                        initialValue: category,
                        dropdownColor: cardColor,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                        ),
                        decoration: _inputDecoration(
                          'Category',
                          Icons.category_outlined,
                        ),
                        items: categories.map((item) {
                          return DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          modalSetState(() {
                            category = value;
                          });
                        },
                      ),

                      const SizedBox(height: 16),

                      // AMOUNT

                      TextFormField(
                        controller: amountController,
                        style: TextStyle(
                          color: textColor,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: _inputDecoration(
                          'Amount (LKR)',
                          Icons.payments_outlined,
                        ),
                        validator: (value) {
                          final amount = double.tryParse(value ?? '');

                          if (amount == null ||
                              !amount.isFinite ||
                              amount <= 0) {
                            return 'Enter a valid amount';
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // DUE DATE

                      InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: dueDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            builder: (context, child) {
                              final theme = Theme.of(context);

                              return Theme(
                                data: theme.copyWith(
                                  colorScheme: theme.colorScheme.copyWith(
                                    primary: green,
                                    onPrimary: Colors.white,
                                    surface: cardColor,
                                    onSurface: textColor,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );

                          if (date != null && context.mounted) {
                            modalSetState(() {
                              dueDate = date;
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: _inputDecoration(
                            'Due Date',
                            Icons.calendar_month,
                          ),
                          child: Text(
                            DateFormat('dd MMM yyyy').format(dueDate),
                            style: TextStyle(
                              color: textColor,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // REPEAT BILL

                      DropdownButtonFormField<String>(
                        initialValue: repeat,
                        dropdownColor: cardColor,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                        ),
                        decoration: _inputDecoration(
                          'Repeat Bill',
                          Icons.repeat,
                        ),
                        items: [
                          'Never',
                          'Weekly',
                          'Monthly',
                          'Yearly',
                        ].map((item) {
                          return DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          modalSetState(() {
                            repeat = value;
                          });
                        },
                      ),

                      const SizedBox(height: 16),

                      // REMINDER

                      DropdownButtonFormField<String>(
                        initialValue: reminder,
                        dropdownColor: cardColor,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                        ),
                        decoration: _inputDecoration(
                          'Reminder',
                          Icons.notifications_outlined,
                        ),
                        items: [
                          'None',
                          'On due date',
                          '1 day before',
                          '3 days before',
                          '7 days before',
                        ].map((item) {
                          return DropdownMenuItem(
                            value: item,
                            child: Text(item),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }

                          modalSetState(() {
                            reminder = value;
                          });
                        },
                      ),

                      const SizedBox(height: 16),

                      // NOTES

                      TextFormField(
                        controller: notesController,
                        maxLines: 3,
                        style: TextStyle(
                          color: textColor,
                        ),
                        decoration: _inputDecoration(
                          'Notes (Optional)',
                          Icons.notes,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // SAVE BUTTON

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate() ||
                                      uid == null ||
                                      uid !=
                                          FirebaseAuth
                                              .instance.currentUser?.uid) {
                                    return;
                                  }
                                  modalSetState(() => saving = true);
                                  final amount = double.parse(
                                      amountController.text.trim());
                                  final original = existingBill == null
                                      ? null
                                      : provider.getBillById(
                                          existingBill['id'] as String);
                                  final bool ok;
                                  if (existingBill == null) {
                                    ok = await provider.addBill(
                                        name: nameController.text,
                                        category: category,
                                        amount: amount,
                                        dueDate: dueDate,
                                        repeat: repeat,
                                        reminder: reminder,
                                        notes: notesController.text);
                                  } else if (original != null) {
                                    ok = await provider.updateBill(
                                        original.copyWith(
                                            name: nameController.text,
                                            category: category,
                                            amount: amount,
                                            dueDate: dueDate,
                                            repeat: repeat,
                                            reminder: reminder,
                                            notes: notesController.text));
                                  } else {
                                    ok = false;
                                  }
                                  if (!mounted ||
                                      !sheetContext.mounted ||
                                      uid !=
                                          FirebaseAuth
                                              .instance.currentUser?.uid) {
                                    return;
                                  }
                                  modalSetState(() => saving = false);
                                  if (ok) {
                                    setState(() => selectedFilter = 'All');
                                    Navigator.pop(sheetContext);
                                  }
                                  _message(
                                      ok
                                          ? 'Bill saved successfully'
                                          : provider.error ??
                                              'Unable to save bill',
                                      error: !ok);
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(17),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            existingBill == null ? 'Save Bill' : 'Update Bill',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    // Allow the closing sheet animation to finish
    // before disposing its text controllers.
    await Future<void>.delayed(
      const Duration(milliseconds: 400),
    );

    nameController.dispose();
    amountController.dispose();
    notesController.dispose();
  }

  // ==========================================
  // INPUT DECORATION
  // ==========================================

  InputDecoration _inputDecoration(
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: mutedColor,
      ),
      floatingLabelStyle: const TextStyle(
        color: green,
      ),
      prefixIcon: Icon(
        icon,
        color: green,
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF29382D) : const Color(0xFFF8FAF6),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF3C5140) : const Color(0xFFDDE8D7),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: green,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: red,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: red,
          width: 1.5,
        ),
      ),
    );
  }

  // ==========================================
  // EMPTY STATE
  // ==========================================

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(35),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 45,
              color: green,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No bills found',
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            selectedFilter == 'All'
                ? 'Add a bill to manage your payments'
                : 'No ${selectedFilter.toLowerCase()} bills available',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _provider.isSaving || !_provider.isLoggedIn
                ? null
                : () => _showBillForm(),
            icon: const Icon(Icons.add),
            label: const Text('Add Bill'),
            style: FilledButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
