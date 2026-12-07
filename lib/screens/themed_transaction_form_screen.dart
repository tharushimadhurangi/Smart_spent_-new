import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import '../wideget/bank_account_selector.dart';
import '../wideget/category_selector_strip.dart';
import '../wideget/smart_spend_logo.dart';

/// Shared modern Add Income / Add Expense screen without an on-screen keypad,
/// styled in SmartSpend's Green & White theme with Bills/Reports background.
class ThemedTransactionFormScreen extends StatefulWidget {
  final bool isIncome;

  const ThemedTransactionFormScreen({super.key, required this.isIncome});

  @override
  State<ThemedTransactionFormScreen> createState() =>
      _ThemedTransactionFormScreenState();
}

class _ThemedTransactionFormScreenState
    extends State<ThemedTransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  late bool _isIncome;
  late String _selectedCategoryId;
  String _selectedBankAccount = '';
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _isIncome = widget.isIncome;
    _selectedCategoryId = _defaultCategoryFor(_isIncome);
    final accounts = context.read<TransactionProvider>().bankAccounts;
    _selectedBankAccount = BankAccountOptions.resolveInitial(
      null,
      available: accounts,
    );
  }

  String _defaultCategoryFor(bool isIncome) {
    final list = isIncome
        ? TransactionCategory.incomeCategories
        : TransactionCategory.expenseCategories;
    return list.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _switchType(bool toIncome) {
    if (_isIncome == toIncome) return;
    setState(() {
      _isIncome = toIncome;
      _selectedCategoryId = _defaultCategoryFor(toIncome);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          DateTime.now().hour,
          DateTime.now().minute,
        );
      });
    }
  }

  String _shortDateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final mon = months[date.month - 1];
    return isToday
        ? 'Today, $mon ${date.day}'
        : '$mon ${date.day}, ${date.year}';
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid positive amount'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final provider = context.read<TransactionProvider>();
    final effectiveAccount = _selectedBankAccount.trim().isEmpty
        ? 'Cash Wallet'
        : _selectedBankAccount.trim();

    if (!_isIncome) {
      final balanceError = provider.validateExpenseBalance(
        amount: amount,
        paymentMethod: effectiveAccount,
      );
      if (balanceError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(balanceError),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final now = DateTime.now();
    final notesText = _notesController.text.trim();

    final item = TransactionItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      amount: amount,
      type: _isIncome ? TransactionType.income : TransactionType.expense,
      categoryId: _selectedCategoryId,
      date: _selectedDate,
      paymentMethod: effectiveAccount,
      notes: notesText.isEmpty ? null : notesText,
      createdAt: now,
    );

    provider.addTransaction(item);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          effectiveAccount.isNotEmpty
              ? (_isIncome
                  ? 'Income saved to $effectiveAccount (${item.formattedAmount})'
                  : 'Expense deducted from $effectiveAccount (${item.formattedAmount})')
              : (_isIncome
                  ? 'Income saved (${item.formattedAmount})'
                  : 'Expense saved (${item.formattedAmount})'),
        ),
        backgroundColor: _isIncome ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = SmartSpendThemeTokens.muted(context);
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);
    final bgColor = SmartSpendThemeTokens.pageBackground(context);

    final accentColor = _isIncome ? AppColors.primary : AppColors.error;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: Back + SmartSpendLogo on LEFT, badge on RIGHT
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: borderColor),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: textColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const SmartSpendLogo(scale: 0.85),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _isIncome ? 'Add Income' : 'Add Expense',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Segmented Expense | Income toggle pill
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    _buildModePill(
                      label: 'Expense',
                      selected: !_isIncome,
                      activeColor: AppColors.error,
                      mutedColor: mutedColor,
                      onTap: () => _switchType(false),
                    ),
                    _buildModePill(
                      label: 'Income',
                      selected: _isIncome,
                      activeColor: AppColors.primary,
                      mutedColor: mutedColor,
                      onTap: () => _switchType(true),
                    ),
                  ],
                ),
              ),
            ),

            // Scrollable form body (native keyboard input, no on-screen keypad)
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Amount Card with Quick Amount Pills
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.35),
                            width: 1.3,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _isIncome
                                  ? 'Income Amount (LKR)'
                                  : 'Expense Amount (LKR)',
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    'Rs ',
                                    style: TextStyle(
                                      color: accentColor,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  IntrinsicWidth(
                                    child: TextFormField(
                                      controller: _amountController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.allow(
                                          RegExp(r'^\d*\.?\d{0,2}'),
                                        ),
                                      ],
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: textColor,
                                        fontSize: 38,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '0.00',
                                        hintStyle: TextStyle(
                                          color:
                                              mutedColor.withValues(alpha: 0.5),
                                          fontSize: 36,
                                          fontWeight: FontWeight.w900,
                                        ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        errorBorder: InputBorder.none,
                                        focusedErrorBorder: InputBorder.none,
                                        filled: false,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                      validator: (value) {
                                        if (value == null ||
                                            value.trim().isEmpty) {
                                          return 'Enter amount';
                                        }
                                        final parsed = double.tryParse(
                                          value.replaceAll(',', ''),
                                        );
                                        if (parsed == null || parsed <= 0) {
                                          return 'Invalid amount';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!_isIncome) ...[
                              const SizedBox(height: 10),
                              Builder(
                                builder: (context) {
                                  final provider =
                                      context.watch<TransactionProvider>();
                                  final effectiveAcc =
                                      _selectedBankAccount.trim().isEmpty
                                          ? 'Cash Wallet'
                                          : _selectedBankAccount.trim();
                                  final spendable =
                                      provider.availableExpenseLimitFor(
                                    effectiveAcc,
                                  );
                                  final isZero = spendable <= 0;
                                  final text = isZero
                                      ? 'Balance is Rs 0.00 — Add balance to spend'
                                      : (provider.isBalanceVisible
                                          ? 'Available: ${TransactionItem.formatCurrency(spendable)}'
                                          : 'Available: Rs ••••••');

                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: (isZero
                                              ? AppColors.error
                                              : AppColors.primary)
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      text,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: isZero
                                            ? AppColors.error
                                            : AppColors.primary,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Title & Date section
                      Text(
                        'Details & Date',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _titleController,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                fillColor: surfaceColor,
                                hintText: _isIncome
                                    ? 'e.g., Monthly Salary'
                                    : 'e.g., Grocery Shopping',
                                prefixIcon: Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: mutedColor,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Enter a title';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: _pickDate,
                                child: Container(
                                  height: 52,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: surfaceColor,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: borderColor),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.calendar_today_rounded,
                                        size: 15,
                                        color: accentColor,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          _shortDateLabel(_selectedDate),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: textColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Category Horizontal Selector with + Add Category trigger
                      CategorySelectorStrip(
                        isIncome: _isIncome,
                        selectedCategoryId: _selectedCategoryId,
                        accentColor: accentColor,
                        onSelected: (catId) {
                          setState(() {
                            _selectedCategoryId = catId;
                          });
                        },
                      ),

                      const SizedBox(height: 18),

                      // Select Bank Account
                      BankAccountSelector(
                        selectedAccount: _selectedBankAccount,
                        accentColor: accentColor,
                        onSelected: (account) {
                          setState(() {
                            _selectedBankAccount = account;
                          });
                        },
                      ),

                      const SizedBox(height: 18),

                      // Notes (Optional)
                      Text(
                        'Notes (Optional)',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        style: TextStyle(color: textColor, fontSize: 14),
                        decoration: InputDecoration(
                          fillColor: surfaceColor,
                          hintText: 'Add optional details or remarks...',
                          prefixIcon: Icon(
                            Icons.notes_rounded,
                            color: mutedColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Sticky Bottom Save Button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: _isIncome
                      ? AppTheme.primaryGradient
                      : const LinearGradient(
                          colors: [AppColors.error, Color(0xFFB91C1C)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isIncome ? 'Save Income' : 'Save Expense',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModePill({
    required String label,
    required bool selected,
    required Color activeColor,
    required Color mutedColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? activeColor.withValues(alpha: 0.14)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected
                  ? activeColor.withValues(alpha: 0.35)
                  : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? activeColor : mutedColor,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
