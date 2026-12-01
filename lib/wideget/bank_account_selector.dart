import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../services/transaction_storage.dart';
import '../theme/app_theme.dart';
import 'smart_spend_logo.dart';

/// Shared bank account options and selector widget used across Member 02
/// transaction forms, synced live with Bank Accounts added from the Menu Bar.
class BankAccountOptions {
  static List<String> get accounts => TransactionStorage.defaultBankAccounts;

  static String resolveInitial(String? existing, {List<String>? available}) {
    final fallback = (available != null && available.isNotEmpty)
        ? available.first
        : accounts.first;
    if (existing == null ||
        existing.trim().isEmpty ||
        existing == 'Bank Account' ||
        existing == 'Bank Transfer') {
      return fallback;
    }
    return existing;
  }

  static List<String> allWith(String current, {List<String>? base}) {
    final source = base ?? accounts;
    if (source.contains(current) || current.trim().isEmpty) {
      return source;
    }
    return [current, ...source];
  }

  static IconData iconFor(String account) {
    if (account.toLowerCase().contains('cash')) {
      return Icons.account_balance_wallet_rounded;
    }
    return Icons.account_balance_rounded;
  }
}

/// Sleek bank account selector synced with user's saved Bank Accounts.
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

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = SmartSpendThemeTokens.muted(context);
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);

    final providerAccounts = context.watch<TransactionProvider>().bankAccounts;
    final options = BankAccountOptions.allWith(
      selectedAccount,
      base: providerAccounts,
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((account) {
            final isSelected = account == selectedAccount;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelected(account),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? accentColor.withValues(alpha: 0.13)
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
                        BankAccountOptions.iconFor(account),
                        size: 16,
                        color: isSelected ? accentColor : mutedColor,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        account,
                        style: TextStyle(
                          color: isSelected ? accentColor : textColor,
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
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
          }).toList(),
        ),
      ],
    );
  }
}
