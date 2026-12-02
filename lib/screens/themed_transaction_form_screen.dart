import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import '../wideget/bank_account_selector.dart';
import '../wideget/smart_spend_logo.dart';

/// Shared modern Add Income / Add Expense screen inspired by clean fintech
/// transaction entry UX, strictly styled in SmartSpend's Green & White AppTheme.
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
    super.dispose();
  }

  void _switchType(bool toIncome) {
    if (_isIncome == toIncome) return;
    setState(() {
      _isIncome = toIncome;
      _selectedCategoryId = _defaultCategoryFor(toIncome);
    });
  }

  void _onKeypadTap(String key) {
    final current = _amountController.text;
    String next = current;

    if (key == 'BACK') {
      if (current.isNotEmpty) {
        next = current.substring(0, current.length - 1);
      }
    } else if (key == '.') {
      if (!current.contains('.')) {
        next = current.isEmpty ? '0.' : '$current.';
      }
    } else {
      if (current.contains('.')) {
        final decimals = current.split('.').last;
        if (decimals.length >= 2) return;
      }
      if (current == '0') {
        next = key;
      } else if (current.length < 10) {
        next = '$current$key';
      }
    }

    setState(() {
      _amountController.text = next;
      _amountController.selection =
          TextSelection.collapsed(offset: next.length);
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
    return isToday ? 'Today, $mon ${date.day}' : '$mon ${date.day}, ${date.year}';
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
    final effectiveAccount = _selectedBankAccount.trim().isNotEmpty
        ? _selectedBankAccount
        : (provider.bankAccounts.isNotEmpty
            ? provider.bankAccounts.first.displayLabel
            : '');

    if (effectiveAccount.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add and select a bank account first'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final now = DateTime.now();

    final item = TransactionItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      amount: amount,
      type: _isIncome ? TransactionType.income : TransactionType.expense,
      categoryId: _selectedCategoryId,
      date: _selectedDate,
      paymentMethod: effectiveAccount,
      createdAt: now,
    );

    provider.addTransaction(item);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isIncome
              ? 'Income saved (${item.formattedAmount})'
              : 'Expense saved (${item.formattedAmount})',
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

    final accentColor = _isIncome ? AppColors.primary : AppColors.error;
    final categories = _isIncome
        ? TransactionCategory.incomeCategories
        : TransactionCategory.expenseCategories;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: Back + SmartSpendLogo on LEFT, Add badge on RIGHT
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
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 6),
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
                      textColor: textColor,
                      mutedColor: mutedColor,
                      onTap: () => _switchType(false),
                    ),
                    _buildModePill(
                      label: 'Income',
                      selected: _isIncome,
                      activeColor: AppColors.primary,
                      textColor: textColor,
                      mutedColor: mutedColor,
                      onTap: () => _switchType(true),
                    ),
                  ],
                ),
              ),
            ),

            // Scrollable form body
            Expanded(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Rs Amount display + keyboard editable field
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _isIncome ? 'Income Amount' : 'Expense Amount',
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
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
                                      hintText: '0',
                                      hintStyle: TextStyle(
                                        color: mutedColor.withValues(alpha: 0.6),
                                        fontSize: 38,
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
                                    onChanged: (_) => setState(() {}),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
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
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Category Horizontal Icon Cards
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Category',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${categories.length} categories',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 82,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (context, index) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final cat = categories[index];
                            final selected = cat.id == _selectedCategoryId;
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () {
                                  setState(() {
                                    _selectedCategoryId = cat.id;
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  width: 82,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? accentColor.withValues(alpha: 0.13)
                                        : surfaceColor,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color:
                                          selected ? accentColor : borderColor,
                                      width: selected ? 1.6 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        cat.icon,
                                        size: 23,
                                        color: selected
                                            ? accentColor
                                            : cat.color,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        cat.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: selected
                                              ? accentColor
                                              : textColor,
                                          fontSize: 11.5,
                                          fontWeight: selected
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Compact Note/Title + Date Pill Row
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
                                hintText: _isIncome
                                    ? 'Add title / note...'
                                    : 'Add title / note...',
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
                                  return 'Enter a note or title';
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

                      const SizedBox(height: 16),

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

                      const SizedBox(height: 16),

                      // Clean 3x4 Numeric Keypad
                      _buildKeypad(
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textColor: textColor,
                        accentColor: accentColor,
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
    required Color textColor,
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

  Widget _buildKeypad({
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color accentColor,
  }) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', 'BACK'],
    ];

    return Column(
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: row.map((key) {
              final isBack = key == 'BACK';
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _onKeypadTap(key),
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: isBack
                              ? accentColor.withValues(alpha: 0.08)
                              : surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Center(
                          child: isBack
                              ? Icon(
                                  Icons.backspace_outlined,
                                  size: 19,
                                  color: accentColor,
                                )
                              : Text(
                                  key,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
