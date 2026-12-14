import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../models/bank_account_model.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import '../wideget/add_bank_account_dialog.dart';
import '../wideget/smart_spend_logo.dart';

class BankAccountsScreen extends StatefulWidget {
  const BankAccountsScreen({super.key});

  @override
  State<BankAccountsScreen> createState() => _BankAccountsScreenState();
}

class _BankAccountsScreenState extends State<BankAccountsScreen> {
  String filter = 'All';

  bool busy = false;

  // ==========================================
  // CURRENCY FORMAT - DOUBLE
  // ==========================================

  final NumberFormat _currencyFormat = NumberFormat(
    '#,##0.00',
    'en_US',
  );

  String _money(num amount, bool hidden) {
    if (hidden) {
      return 'Rs ••••••';
    }

    final double value = amount.toDouble();

    return 'Rs. ${_currencyFormat.format(value)}';
  }

  // ==========================================
  // DEACTIVATE / REACTIVATE ACCOUNT
  // ==========================================

  Future<void> _toggle(BankAccount account) async {
    final provider = context.read<TransactionProvider>();

    final uid = provider.currentUserId;

    final action = account.isActive ? 'Deactivate' : 'Reactivate';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$action account'),
        content: Text(
          '${account.displayLabel}\n'
          'Existing transactions and balances will be retained.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );

    if (!mounted ||
        confirmed != true ||
        busy ||
        uid != provider.currentUserId) {
      return;
    }

    setState(() => busy = true);

    try {
      if (account.isActive) {
        await provider.removeBankAccount(account.id);
      } else {
        final updated = await provider.updateBankAccount(
          account.copyWith(isActive: true),
        );

        if (!updated) {
          throw StateError(
            'Account could not be reactivated.',
          );
        }
      }

      if (!mounted || uid != provider.currentUserId) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$action successful'),
        ),
      );
    } catch (error) {
      if (!mounted || uid != provider.currentUserId) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  // ==========================================
  // MAIN UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const SmartSpendLogo(scale: 0.85),
      ),
      body: SafeArea(
        child: Consumer<TransactionProvider>(
          builder: (context, provider, _) {
            final accounts = provider.allBankAccounts;

            final active = accounts.where((a) => a.isActive).length;

            final visible = accounts.where((a) {
              return filter == 'All' ||
                  (filter == 'Active' ? a.isActive : !a.isActive);
            }).toList();

            final hidden = !provider.isBalanceVisible;

            final ready =
                !provider.isLoading && provider.firebaseError == null && !busy;

            // Combined account balance as double
            final double combinedBalance =
                provider.totalBankAccountsBalance.toDouble();

            return RefreshIndicator(
              onRefresh: provider.refreshTransactions,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  // ==================================
                  // PAGE TITLE
                  // ==================================

                  Text(
                    'Bank Accounts',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Text(
                    'Manage accounts used in Income & Expenses',
                  ),

                  const SizedBox(height: 16),

                  // ==================================
                  // COMBINED ACCOUNT BALANCE
                  // ==================================

                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_rounded,
                          color: Colors.white,
                          size: 30,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Combined Account Balance',
                                style: TextStyle(
                                  color: Colors.white,
                                ),
                              ),

                              // Display decimal balance
                              Text(
                                provider.isLoading ||
                                        provider.firebaseError != null
                                    ? 'Unavailable'
                                    : _money(
                                        combinedBalance,
                                        hidden,
                                      ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              Text(
                                '$active active • '
                                '${accounts.length - active} inactive',
                                style: const TextStyle(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: provider.toggleBalanceVisibility,
                          tooltip: hidden ? 'Show balance' : 'Hide balance',
                          icon: Icon(
                            hidden
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ==================================
                  // ADD BANK ACCOUNT
                  // ==================================

                  FilledButton.icon(
                    onPressed: ready
                        ? () => AddBankAccountSheet.show(
                              context,
                            )
                        : null,
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'Add New Bank Account',
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ==================================
                  // ACCOUNT FILTERS
                  // ==================================

                  Wrap(
                    spacing: 8,
                    children: [
                      'All',
                      'Active',
                      'Inactive',
                    ].map((value) {
                      return ChoiceChip(
                        label: Text(value),
                        selected: filter == value,
                        onSelected: (_) {
                          setState(() {
                            filter = value;
                          });
                        },
                      );
                    }).toList(),
                  ),

                  // ==================================
                  // LOADING
                  // ==================================

                  if (provider.isLoading || busy)
                    const LinearProgressIndicator(),

                  // ==================================
                  // FIREBASE ERROR
                  // ==================================

                  if (provider.firebaseError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      provider.firebaseError!,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                      ),
                    ),
                    TextButton(
                      onPressed: busy ? null : provider.refreshTransactions,
                      child: const Text('Retry'),
                    ),
                  ],

                  // ==================================
                  // EMPTY ACCOUNT LIST
                  // ==================================

                  if (!provider.isLoading &&
                      provider.firebaseError == null &&
                      visible.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No accounts in this filter',
                        ),
                      ),
                    ),

                  // ==================================
                  // BANK ACCOUNT LIST
                  // ==================================

                  if (!provider.isLoading && provider.firebaseError == null)
                    ...visible.map((account) {
                      final linked = provider.transactions.where(
                        (tx) =>
                            tx.paymentMethod.trim().toLowerCase() ==
                            account.displayLabel.toLowerCase(),
                      );

                      // ==================================
                      // DOUBLE INCOME
                      // ==================================

                      final double income =
                          linked.where((tx) => tx.isIncome).fold<double>(
                                0.0,
                                (sum, tx) => sum + tx.amount.toDouble(),
                              );

                      // ==================================
                      // DOUBLE EXPENSE
                      // ==================================

                      final double expense =
                          linked.where((tx) => tx.isExpense).fold<double>(
                                0.0,
                                (sum, tx) => sum + tx.amount.toDouble(),
                              );

                      // ==================================
                      // DOUBLE BALANCES
                      // ==================================

                      final double currentBalance =
                          provider.currentBalanceFor(account).toDouble();

                      final double initialBalance =
                          account.initialBalance.toDouble();

                      return Card(
                        margin: const EdgeInsets.only(
                          top: 12,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ==========================
                              // ACCOUNT HEADER
                              // ==========================

                              Row(
                                children: [
                                  Icon(
                                    BankAccountTypes.iconFor(
                                      account.accountType,
                                    ),
                                    color: AppColors.primary,
                                    size: 30,
                                  ),

                                  const SizedBox(width: 12),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          account.displayLabel,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          '${account.accountType} • '
                                          '${account.isActive ? "Active" : "Inactive"}',
                                        ),
                                      ],
                                    ),
                                  ),

                                  // ======================
                                  // ACCOUNT MENU
                                  // ======================

                                  PopupMenuButton<String>(
                                    enabled: ready,
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        AddBankAccountSheet.show(
                                          context,
                                          existing: account,
                                        );
                                      } else {
                                        _toggle(account);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      if (account.isActive)
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Text(
                                            'Edit account',
                                          ),
                                        ),
                                      PopupMenuItem(
                                        value: 'toggle',
                                        child: Text(
                                          account.isActive
                                              ? 'Deactivate'
                                              : 'Reactivate',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              // ==========================
                              // CURRENT BALANCE
                              // ==========================

                              const Text('Current Balance'),

                              Text(
                                _money(
                                  currentBalance,
                                  hidden,
                                ),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              // ==========================
                              // INITIAL BALANCE
                              // ==========================

                              Text(
                                'Initial: '
                                '${_money(initialBalance, hidden)}',
                              ),

                              const Divider(),

                              // ==========================
                              // INCOME & EXPENSE
                              // ==========================

                              Row(
                                children: [
                                  // Income
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('Income'),
                                        Text(
                                          _money(
                                            income,
                                            hidden,
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Expenses
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('Expenses'),
                                        Text(
                                          _money(
                                            expense,
                                            hidden,
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.error,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
