import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/bank_account_model.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';

class AddBankAccountSheet extends StatefulWidget {
  final BankAccount? existing;

  const AddBankAccountSheet({
    super.key,
    this.existing,
  });

  static Future<BankAccount?> show(
    BuildContext context, {
    BankAccount? existing,
  }) {
    return showModalBottomSheet<BankAccount>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => AddBankAccountSheet(
        existing: existing,
      ),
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
  late final TextEditingController _notesController;

  late String _selectedType;

  bool _saving = false;

  String? _error;
  String? _newId;

  // ==========================================
  // INITIALIZE CONTROLLERS
  // ==========================================

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;

    _bankNameController = TextEditingController(
      text: existing?.bankName ?? '',
    );

    _accountNameController = TextEditingController(
      text: existing?.accountName ?? '',
    );

    // Always display two decimal places
    _initialBalanceController = TextEditingController(
      text: (existing?.initialBalance ?? 0.0).toDouble().toStringAsFixed(2),
    );

    _selectedType = existing?.accountType ?? BankAccountTypes.all.first;

    _notesController = TextEditingController(
      text: existing?.notes ?? '',
    );
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _bankNameController.dispose();
    _accountNameController.dispose();
    _initialBalanceController.dispose();
    _notesController.dispose();

    super.dispose();
  }

  // ==========================================
  // PARSE DECIMAL BALANCE
  // ==========================================

  double? _parseBalance(String value) {
    final cleaned = value.trim().replaceAll(',', '');

    final double? amount = double.tryParse(
      cleaned.isEmpty ? '0.00' : cleaned,
    );

    if (amount == null || !amount.isFinite || amount < 0.0) {
      return null;
    }

    return amount;
  }

  // ==========================================
  // SAVE BANK ACCOUNT
  // ==========================================

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    final double? balance = _parseBalance(
      _initialBalanceController.text,
    );

    if (balance == null) {
      setState(() {
        _error = 'Please enter a valid balance.';
      });

      return;
    }

    final provider = context.read<TransactionProvider>();

    final uid = provider.currentUserId;

    final messenger = ScaffoldMessenger.of(context);

    final existing = widget.existing;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final now = DateTime.now();

      final account = (existing ??
              BankAccount(
                id: _newId ??= (uid == null
                    ? now.microsecondsSinceEpoch.toString()
                    : FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .collection('bank_accounts')
                        .doc()
                        .id),
                bankName: '',
                accountName: '',
                accountType: _selectedType,
                createdAt: now,
              ))
          .copyWith(
        bankName: _bankNameController.text.trim(),

        accountName: _accountNameController.text.trim(),

        accountType: _selectedType,

        // Save decimal amount as double
        initialBalance: balance.toDouble(),

        notes: _notesController.text.trim(),

        updatedAt: now,
      );

      if (provider.isLoading || provider.firebaseError != null) {
        throw StateError(
          'Account data is not ready. Refresh and try again.',
        );
      }

      final success = existing == null
          ? await provider.addBankAccount(account)
          : await provider.updateBankAccount(account);

      if (!mounted) {
        return;
      }

      if (uid != provider.currentUserId) {
        setState(() {
          _error = 'User session changed. Close this form.';
        });

        return;
      }

      if (!success) {
        setState(() {
          _error = 'Account could not be saved. '
              'Check for duplicate names or refresh the accounts.';
        });

        return;
      }

      setState(() {
        _saving = false;
      });

      Navigator.of(context).pop(account);

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${existing == null ? "Added" : "Updated"} '
            '"${account.displayLabel}"',
          ),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
        });
      }
    } finally {
      if (mounted && _saving) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // ==========================================
  // MAIN UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    final surfaceColor = Theme.of(context).cardColor;

    final borderColor = Theme.of(context).dividerColor;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final isEditing = widget.existing != null;

    final lockNames =
        isEditing && context.watch<TransactionProvider>().currentUserId != null;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + bottomInset,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(28),
        ),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: AbsorbPointer(
        absorbing: _saving,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==================================
                // TOP HANDLE
                // ==================================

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

                // ==================================
                // HEADER
                // ==================================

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
                            'Available in Income & Expense '
                            'account selection',
                            style: TextStyle(
                              color: mutedColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      icon: Icon(
                        Icons.close_rounded,
                        color: mutedColor,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ==================================
                // BANK NAME
                // ==================================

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
                  readOnly: lockNames,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14.5,
                  ),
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

                // ==================================
                // BANK SUGGESTIONS
                // ==================================

                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _bankSuggestions.map((bank) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: lockNames
                          ? null
                          : () {
                              _bankNameController.text = bank;

                              _bankNameController.selection =
                                  TextSelection.collapsed(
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
                          border: Border.all(
                            color: borderColor,
                          ),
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

                // ==================================
                // ACCOUNT NAME
                // ==================================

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
                  readOnly: lockNames,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14.5,
                  ),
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

                // ==================================
                // ACCOUNT TYPE
                // ==================================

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
                        onTap: () {
                          setState(() {
                            _selectedType = type;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(
                            milliseconds: 160,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary.withValues(
                                    alpha: 0.14,
                                  )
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

                // ==================================
                // INITIAL BALANCE - DOUBLE
                // ==================================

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

                  // Enable decimal keyboard
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: false,
                  ),

                  // Allow maximum two decimal places
                  inputFormatters: [
                    TextInputFormatter.withFunction(
                      (oldValue, newValue) {
                        final valid = RegExp(
                          r'^\d*\.?\d{0,2}$',
                        ).hasMatch(newValue.text);

                        return valid ? newValue : oldValue;
                      },
                    ),
                  ],

                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),

                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixText: 'Rs. ',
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

                  // Validate double amount
                  validator: (val) {
                    final double? parsed = _parseBalance(val ?? '');

                    if (parsed == null) {
                      return 'Enter a valid non-negative balance';
                    }

                    return null;
                  },

                  // Format when editing is completed
                  onEditingComplete: () {
                    final double? amount = _parseBalance(
                      _initialBalanceController.text,
                    );

                    if (amount != null) {
                      _initialBalanceController.text =
                          amount.toStringAsFixed(2);

                      _initialBalanceController.selection =
                          TextSelection.collapsed(
                        offset: _initialBalanceController.text.length,
                      );
                    }

                    FocusScope.of(context).unfocus();
                  },
                ),

                const SizedBox(height: 16),

                // ==================================
                // ACCOUNT NAME PROTECTION
                // ==================================

                if (lockNames)
                  const Text(
                    'Account names are locked to preserve '
                    'transaction links.',
                  ),

                // ==================================
                // NOTES
                // ==================================

                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  maxLength: 250,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    prefixIcon: Icon(
                      Icons.notes_rounded,
                    ),
                  ),
                ),

                // ==================================
                // ERROR MESSAGE
                // ==================================

                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),

                const SizedBox(height: 22),

                // ==================================
                // SAVE BUTTON
                // ==================================

                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(
                          alpha: 0.25,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isEditing
                                    ? 'Save Bank Account'
                                    : 'Save Account',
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
      ),
    );
  }
}
