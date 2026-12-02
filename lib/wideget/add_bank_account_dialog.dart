import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/bank_account_model.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import 'smart_spend_logo.dart';

/// Shared modal bottom sheet for adding or editing a structured Bank Account
/// (Bank Name, Account Name, Type, and Initial Balance).
class AddBankAccountSheet extends StatefulWidget {
  final BankAccount? existing;

  const AddBankAccountSheet({super.key, this.existing});

  static Future<BankAccount?> show(
    BuildContext context, {
    BankAccount? existing,
  }) {
    return showModalBottomSheet<BankAccount>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddBankAccountSheet(existing: existing),
    );
  }

  @override
  State<AddBankAccountSheet> createState() => _AddBankAccountSheetState();
}

class _AddBankAccountSheetState extends State<AddBankAccountSheet> {
  static const List<String> _bankSuggestions = [
    'Sampath Bank',
    'Commercial Bank',
    'Bank of Ceylon',
    'HNB',
    "People's Bank",
    'NSB',
    'Seylan Bank',
    'NDB Bank',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bankNameController;
  late final TextEditingController _accountNameController;
  late final TextEditingController _initialBalanceController;
  late String _selectedType;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _bankNameController = TextEditingController(text: existing?.bankName ?? '');
    _accountNameController =
        TextEditingController(text: existing?.accountName ?? '');
    _initialBalanceController = TextEditingController(
      text: existing == null
          ? '0'
          : existing.initialBalance.toStringAsFixed(
              existing.initialBalance.truncateToDouble() ==
                      existing.initialBalance
                  ? 0
                  : 2,
            ),
    );
    _selectedType = existing?.accountType ?? BankAccountTypes.all.first;
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _accountNameController.dispose();
    _initialBalanceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final rawBalance = _initialBalanceController.text.trim().replaceAll(',', '');
    final initialBalance = rawBalance.isEmpty ? 0.0 : double.tryParse(rawBalance);
    if (initialBalance == null || initialBalance < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid initial balance (0 or more)'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final provider = context.read<TransactionProvider>();
    final now = DateTime.now();

    if (widget.existing != null) {
      final updated = widget.existing!.copyWith(
        bankName: _bankNameController.text.trim(),
        accountName: _accountNameController.text.trim(),
        accountType: _selectedType,
        initialBalance: initialBalance,
      );
      await provider.updateBankAccount(updated);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Updated "${updated.displayLabel}"'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final created = BankAccount(
      id: now.millisecondsSinceEpoch.toString(),
      bankName: _bankNameController.text.trim(),
      accountName: _accountNameController.text.trim(),
      accountType: _selectedType,
      initialBalance: initialBalance,
      createdAt: now,
    );

    final added = await provider.addBankAccount(created);
    if (!mounted) return;
    if (!added) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A bank account with this name already exists'),
          backgroundColor: AppColors.warning,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.of(context).pop(created);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added "${created.displayLabel}"'),
        backgroundColor: AppColors.primary,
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existing != null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: borderColor),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEditing
                              ? 'Edit Bank Account'
                              : 'Add New Bank Account',
                          style: TextStyle(
                            color: textColor,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Available in Income & Expense account selection',
                          style: TextStyle(color: mutedColor, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: mutedColor),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 1. Bank Name
              Text(
                'Bank Name',
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _bankNameController,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: textColor, fontSize: 14.5),
                decoration: InputDecoration(
                  hintText: 'e.g., Sampath Bank, Commercial Bank',
                  prefixIcon: Icon(
                    Icons.account_balance_rounded,
                    color: mutedColor,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter bank name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _bankSuggestions.map((bank) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      _bankNameController.text = bank;
                      _bankNameController.selection = TextSelection.collapsed(
                        offset: bank.length,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        bank,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 16),

              // 2. Account Name
              Text(
                'Account Name',
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _accountNameController,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: textColor, fontSize: 14.5),
                decoration: InputDecoration(
                  hintText: 'e.g., Main Savings, Salary Account',
                  prefixIcon: Icon(
                    Icons.badge_outlined,
                    color: mutedColor,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter account name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // 3. Account Type
              Text(
                'Account Type',
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BankAccountTypes.all.map((type) {
                  final selected = type == _selectedType;
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _selectedType = type),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary.withValues(alpha: 0.14)
                              : surfaceColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? AppColors.primary : borderColor,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              BankAccountTypes.iconFor(type),
                              size: 15,
                              color:
                                  selected ? AppColors.primary : mutedColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              type,
                              style: TextStyle(
                                color:
                                    selected ? AppColors.primary : textColor,
                                fontSize: 12.5,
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
                }).toList(),
              ),

              const SizedBox(height: 16),

              // 4. Initial Balance
              Text(
                'Initial Balance (LKR)',
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _initialBalanceController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  hintText: '0.00',
                  prefixText: 'Rs ',
                  prefixStyle: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                  prefixIcon: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: mutedColor,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return null;
                  final parsed = double.tryParse(val.trim().replaceAll(',', ''));
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative balance';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 22),

              Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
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
                      borderRadius: BorderRadius.circular(26),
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
                        isEditing ? 'Save Bank Account' : 'Save Account',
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
            ],
          ),
        ),
      ),
    );
  }
}
