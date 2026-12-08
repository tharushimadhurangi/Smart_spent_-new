import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../models/bank_account_model.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import 'add_bank_account_dialog.dart';

class BankAccountOptions {
  static String resolveInitial(
    String? existing, {
    List<BankAccount>? available,
  }) {
    if (existing != null &&
        existing.trim().isNotEmpty &&
        existing != 'Bank Account' &&
        existing != 'Bank Transfer') {
      return existing;
    }

    if (available != null && available.isNotEmpty) {
      return available.first.displayLabel;
    }

    return '';
  }

  static IconData iconFor(
    String label, {
    List<BankAccount>? available,
  }) {
    if (available != null) {
      for (final acc in available) {
        if (acc.displayLabel.toLowerCase() == label.trim().toLowerCase()) {
          return BankAccountTypes.iconFor(acc.accountType);
        }
      }
    }

    if (label.toLowerCase().contains('cash')) {
      return Icons.account_balance_wallet_rounded;
    }

    if (label.toLowerCase().contains('card')) {
      return Icons.credit_card_rounded;
    }

    return Icons.account_balance_rounded;
  }
}

class BankAccountSelector extends StatelessWidget {
  final String selectedAccount;
  final Color accentColor;
  final ValueChanged<String> onSelected;
  final String label;

  const BankAccountSelector({
    super.key,
    required this.selectedAccount,
    required this.onSelected,
    this.accentColor = AppColors.primary,
    this.label = 'Select Bank Account',
  });

  // Currency formatting with two decimal places
  static final NumberFormat _currencyFormat = NumberFormat('#,##0.00', 'en_US');

  static String formatCurrency(double amount) {
    return 'Rs. ${_currencyFormat.format(amount)}';
  }

  Future<void> _openAddSheet(BuildContext context) async {
    final created = await AddBankAccountSheet.show(context);

    if (!context.mounted) {
      return;
    }

    if (created != null) {
      onSelected(created.displayLabel);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;

    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    final surfaceColor = Theme.of(context).cardColor;

    final borderColor = Theme.of(context).dividerColor;

    final provider = context.watch<TransactionProvider>();

    final accounts = provider.bankAccounts;

    final hideBalance = !provider.isBalanceVisible;

    final hasLegacyValue = selectedAccount.trim().isNotEmpty &&
        !accounts.any(
          (a) => a.displayLabel == selectedAccount,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.account_balance_rounded,
              size: 16,
              color: accentColor,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (accounts.isEmpty && !hasLegacyValue)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openAddSheet(context),
              icon: const Icon(
                Icons.add_rounded,
                size: 18,
              ),
              label: const Text(
                'Add Bank Account',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                backgroundColor: surfaceColor,
                side: BorderSide(
                  color: AppColors.primary.withValues(
                    alpha: 0.35,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...accounts.map((account) {
                final labelValue = account.displayLabel;

                final isSelected = labelValue == selectedAccount;

                // Balance stored as double
                final double balance =
                    provider.currentBalanceFor(account).toDouble();

                // Always display two decimal places
                final String balanceText =
                    hideBalance ? 'Rs ••••••' : formatCurrency(balance);

                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelected(labelValue),
                    child: AnimatedContainer(
                      duration: const Duration(
                        milliseconds: 160,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? accentColor.withValues(
                                alpha: 0.13,
                              )
                            : surfaceColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? accentColor : borderColor,
                          width: isSelected ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            BankAccountTypes.iconFor(
                              account.accountType,
                            ),
                            size: 16,
                            color: isSelected ? accentColor : mutedColor,
                          ),
                          const SizedBox(width: 7),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                account.accountName,
                                style: TextStyle(
                                  color: isSelected ? accentColor : textColor,
                                  fontSize: 12.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${account.bankName} • '
                                '${account.accountType}',
                                style: TextStyle(
                                  color: mutedColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                balanceText,
                                style: TextStyle(
                                  color: isSelected
                                      ? accentColor
                                      : AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.check_circle_rounded,
                              size: 15,
                              color: accentColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if (hasLegacyValue)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelected(selectedAccount),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: 0.13,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accentColor,
                          width: 1.6,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_rounded,
                            size: 16,
                            color: accentColor,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            selectedAccount,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _openAddSheet(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(
                        alpha: 0.1,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primary.withValues(
                          alpha: 0.3,
                        ),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_rounded,
                          size: 15,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Add Bank Account',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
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
      ],
    );
  }
}
