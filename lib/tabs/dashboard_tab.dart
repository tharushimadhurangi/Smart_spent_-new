import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/bank_account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/bill_provider.dart';
import '../providers/transaction_provider.dart';
import '../screens/bank_accounts_screen.dart';
import '../screens/transaction_history_screen.dart';
import '../theme/app_theme.dart';
import '../wideget/add_bank_account_dialog.dart';
import '../wideget/bank_account_selector.dart';
import '../wideget/smart_spend_drawer.dart';
import '../wideget/smart_spend_logo.dart';
import '../wideget/transaction_detail_sheet.dart';

class _UpcomingBillPreview {
  final String name;
  final double amount;
  final DateTime dueDate;
  final bool isOverdue;

  const _UpcomingBillPreview({
    required this.name,
    required this.amount,
    required this.dueDate,
    required this.isOverdue,
  });
}

class DashboardTab extends StatefulWidget {
  final VoidCallback? onOpenMenu;
  final void Function(int)? onNavigateTab;
  final VoidCallback? onOpenIncome;
  final VoidCallback? onOpenExpense;
  final ValueListenable<List<Map<String, dynamic>>>? liveBillsNotifier;

  const DashboardTab({
    super.key,
    this.onOpenMenu,
    this.onNavigateTab,
    this.onOpenIncome,
    this.onOpenExpense,
    this.liveBillsNotifier,
  });

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  static const List<List<Color>> _accountCardGradients = [
    [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
    [Color(0xFF1E3A8A), Color(0xFF2563EB), Color(0xFF3B82F6)],
    [Color(0xFF6D28D9), Color(0xFF7C3AED), Color(0xFF8B5CF6)],
    [Color(0xFFB45309), Color(0xFFD97706), Color(0xFFF59E0B)],
  ];

  late final PageController _cardController;
  int _currentCardPage = 0;

  @override
  void initState() {
    super.initState();
    _cardController = PageController(initialPage: 0, viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _cardController.dispose();
    super.dispose();
  }

  String _todayBadge() {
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
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  BillProvider? _tryWatchBills(BuildContext context) {
    try {
      return Provider.of<BillProvider>(context);
    } catch (_) {
      return null;
    }
  }

  List<_UpcomingBillPreview> _collectUpcomingBills(
    BillProvider? billProvider,
    List<Map<String, dynamic>> liveBills,
  ) {
    final result = <_UpcomingBillPreview>[];
    final today = DateUtils.dateOnly(DateTime.now());

    // 1. Live bills added inside BillsTab
    for (final raw in liveBills) {
      if (raw['paid'] == true) continue;
      final due = raw['dueDate'] as DateTime?;
      if (due == null) continue;
      result.add(
        _UpcomingBillPreview(
          name: (raw['name'] ?? 'Bill').toString(),
          amount: ((raw['amount'] ?? 0) as num).toDouble(),
          dueDate: due,
          isOverdue: DateUtils.dateOnly(due).isBefore(today),
        ),
      );
    }

    // 2. Firestore bills synced via BillProvider (if any not already listed)
    if (billProvider != null) {
      for (final bill in billProvider.unpaidBills) {
        final alreadyListed = result.any(
          (e) =>
              e.name.toLowerCase() == bill.name.toLowerCase() &&
              DateUtils.isSameDay(e.dueDate, bill.dueDate),
        );
        if (!alreadyListed) {
          result.add(
            _UpcomingBillPreview(
              name: bill.name,
              amount: bill.amount,
              dueDate: bill.dueDate,
              isOverdue: bill.isOverdue,
            ),
          );
        }
      }
    }

    result.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = SmartSpendThemeTokens.muted(context);
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);
    final billProvider = _tryWatchBills(context);

    final listenable = widget.liveBillsNotifier ??
        ValueNotifier<List<Map<String, dynamic>>>(const []);

    return ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: listenable,
      builder: (context, liveBills, _) {
        final upcomingBills = _collectUpcomingBills(billProvider, liveBills);

        return Consumer<TransactionProvider>(
          builder: (context, provider, _) {
            final isVisible = provider.isBalanceVisible;
            final recent = provider.recentTransactions(3);
            final totalFlow = provider.totalIncome + provider.totalExpenses;
            final incomeRatio = totalFlow <= 0
                ? 0.5
                : (provider.totalIncome / totalFlow).clamp(0.0, 1.0);
            final accounts = provider.bankAccounts;
            final totalCards = 1 + accounts.length + 1;
            final activeDot = _currentCardPage.clamp(0, totalCards - 1);

            return Scaffold(
              backgroundColor: SmartSpendThemeTokens.pageBackground(context),
              body: SafeArea(
                top: widget.onOpenMenu != null,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 10, bottom: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.onOpenMenu != null) ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          onTap: widget.onOpenMenu,
                                          child: Container(
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color: surfaceColor,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                  color: borderColor),
                                            ),
                                            child: Icon(
                                              Icons.menu_rounded,
                                              color: textColor,
                                              size: 22,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const SmartSpendLogo(scale: 0.92),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Greeting + Project-wide Caption + Date Pill
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Hey, ${provider.currentUserName}!',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: textColor,
                                          fontSize: 23,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Manage money, bills & goals smartly',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: mutedColor,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: Text(
                                    _todayBadge(),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Swipeable Card Carousel:
                      // Card 0 = Main Balance Card (always first on login),
                      // followed by each linked Bank Account card + Add card.
                      SizedBox(
                        height: 224,
                        child: PageView.builder(
                          controller: _cardController,
                          itemCount: totalCards,
                          onPageChanged: (index) {
                            setState(() {
                              _currentCardPage = index;
                            });
                          },
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(6, 4, 6, 16),
                                child: _buildMainBalanceCard(
                                  provider: provider,
                                  isVisible: isVisible,
                                  totalFlow: totalFlow,
                                  incomeRatio: incomeRatio,
                                ),
                              );
                            }
                            if (index <= accounts.length) {
                              final acc = accounts[index - 1];
                              final gradient = _accountCardGradients[
                                  (index - 1) % _accountCardGradients.length];
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(6, 4, 6, 16),
                                child: _buildBankAccountCard(
                                  context: context,
                                  provider: provider,
                                  account: acc,
                                  gradientColors: gradient,
                                  isVisible: isVisible,
                                ),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(6, 4, 6, 16),
                              child: _buildAddAccountCard(
                                context: context,
                                surfaceColor: surfaceColor,
                                borderColor: borderColor,
                                textColor: textColor,
                                mutedColor: mutedColor,
                              ),
                            );
                          },
                        ),
                      ),

                      // Smooth Carousel Indicator Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(totalCards, (index) {
                          final selected = index == activeDot;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: selected ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: selected ? AppColors.primary : borderColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          );
                        }),
                      ),

                      const SizedBox(height: 14),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Income & Expense Summary Stat Cards
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatCard(
                                    label: 'Income',
                                    amountText: isVisible
                                        ? TransactionItem.formatCurrency(
                                            provider.totalIncome,
                                          )
                                        : 'Rs ••••••',
                                    icon: Icons.south_west_rounded,
                                    accentColor: AppColors.success,
                                    surfaceColor: surfaceColor,
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    mutedColor: mutedColor,
                                    isDark: isDark,
                                    onTap: widget.onOpenIncome ??
                                        () => widget.onNavigateTab?.call(1),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildStatCard(
                                    label: 'Expense',
                                    amountText: isVisible
                                        ? TransactionItem.formatCurrency(
                                            provider.totalExpenses,
                                          )
                                        : 'Rs ••••••',
                                    icon: Icons.north_east_rounded,
                                    accentColor: AppColors.error,
                                    surfaceColor: surfaceColor,
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    mutedColor: mutedColor,
                                    isDark: isDark,
                                    onTap: widget.onOpenExpense ??
                                        () => widget.onNavigateTab?.call(1),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // Live Upcoming Bills Card + Savings Goals Summary Row
                            Builder(
                              builder: (context) {
                                final double upcomingTotal =
                                    upcomingBills.fold<double>(
                                  0.0,
                                  (sum, bill) => sum + bill.amount,
                                );
                                final String? upcomingAmountText =
                                    upcomingBills.isEmpty
                                        ? null
                                        : (isVisible
                                            ? 'Total: ${TransactionItem.formatCurrency(upcomingTotal)}'
                                            : 'Total: LKR ••••••');

                                return IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: _moduleSummaryTile(
                                          title: 'Upcoming Bills',
                                          subtitle: upcomingBills.isNotEmpty
                                              ? '${upcomingBills.length} unpaid • ${upcomingBills.first.name}'
                                              : 'No upcoming bills',
                                          amountText: upcomingAmountText,
                                          icon: Icons.receipt_long_rounded,
                                          color: AppColors.warning,
                                          surfaceColor: surfaceColor,
                                          borderColor: borderColor,
                                          textColor: textColor,
                                          mutedColor: mutedColor,
                                          onTap: () =>
                                              widget.onNavigateTab?.call(
                                            SmartSpendDrawer.indexBills,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _moduleSummaryTile(
                                          title: 'Savings Goals',
                                          subtitle: 'Track savings targets',
                                          icon: Icons.flag_rounded,
                                          color: AppColors.primary,
                                          surfaceColor: surfaceColor,
                                          borderColor: borderColor,
                                          textColor: textColor,
                                          mutedColor: mutedColor,
                                          onTap: () =>
                                              widget.onNavigateTab?.call(
                                            SmartSpendDrawer.indexGoals,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 22),

                            // Recent Transactions Header
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Recent Transactions',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const TransactionHistoryScreen(),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'See All',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                          ),
                                        ),
                                        SizedBox(width: 3),
                                        Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 11,
                                          color: AppColors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            if (recent.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: surfaceColor,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.receipt_long_outlined,
                                        color: AppColors.primary,
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No transactions yet',
                                      style: TextStyle(
                                        color: textColor,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tap Add Income or Add Expense to start tracking',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: mutedColor,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Column(
                                children: recent.map((item) {
                                  final isIncome =
                                      item.type == TransactionType.income;
                                  final itemColor = isIncome
                                      ? AppColors.success
                                      : AppColors.error;
                                  final cat = item.category;
                                  final accountLabel =
                                      BankAccountOptions.resolveInitial(
                                    item.paymentMethod,
                                    available: provider.bankAccounts,
                                  );

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      color: surfaceColor,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(18),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(18),
                                        onTap: () =>
                                            TransactionDetailSheet.show(
                                          context,
                                          item,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 44,
                                                height: 44,
                                                decoration: BoxDecoration(
                                                  color: cat.color
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(13),
                                                ),
                                                child: Icon(
                                                  cat.icon,
                                                  color: cat.color,
                                                  size: 21,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      item.title,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: textColor,
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      accountLabel.isNotEmpty
                                                          ? '${cat.name} • $accountLabel • ${item.formattedDate}'
                                                          : '${cat.name} • ${item.formattedDate}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: mutedColor,
                                                        fontSize: 11.5,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                item.formattedAmount,
                                                style: TextStyle(
                                                  color: itemColor,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                          ],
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
  }

  Widget _buildMainBalanceCard({
    required TransactionProvider provider,
    required bool isVisible,
    required double totalFlow,
    required double incomeRatio,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF199654),
            AppColors.primary,
            AppColors.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -32,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Text(
                        'Total Available Balance',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: provider.toggleBalanceVisibility,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isVisible
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: Colors.white,
                            size: 15,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isVisible ? 'Hide' : 'Show',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: ClipRect(
                  child: ImageFiltered(
                    imageFilter: isVisible
                        ? ImageFilter.blur(sigmaX: 0, sigmaY: 0)
                        : ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Text(
                      TransactionItem.formatCurrency(
                        provider.availableBalance,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isVisible
                              ? (provider.bankAccounts.isNotEmpty
                                  ? '${provider.bankAccounts.length} linked ${provider.bankAccounts.length == 1 ? 'account' : 'accounts'} • ${provider.transactions.length} tx'
                                  : '${provider.transactions.length} transactions')
                              : 'Tap eye icon to reveal',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          totalFlow <= 0
                              ? 'LKR Ledger'
                              : '${(incomeRatio * 100).round()}% Inflow',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: incomeRatio,
                        minHeight: 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.24),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBankAccountCard({
    required BuildContext context,
    required TransactionProvider provider,
    required BankAccount account,
    required List<Color> gradientColors,
    required bool isVisible,
  }) {
    final currentBalance = provider.currentBalanceFor(account);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BankAccountsScreen()),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: gradientColors.first.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -24,
                top: -28,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.09),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                BankAccountTypes.iconFor(account.accountType),
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    account.accountName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    account.bankName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          account.accountType.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ClipRect(
                      child: ImageFiltered(
                        imageFilter: isVisible
                            ? ImageFilter.blur(sigmaX: 0, sigmaY: 0)
                            : ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Text(
                          TransactionItem.formatCurrency(currentBalance),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isVisible
                            ? 'Opening: ${TransactionItem.formatCurrency(account.initialBalance)}'
                            : 'Tap eye icon to reveal',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            'Manage',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.95),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: Colors.white.withValues(alpha: 0.95),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddAccountCard({
    required BuildContext context,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color mutedColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () => AddBankAccountSheet.show(context),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Add Bank Account',
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Link an account to track its balance card here',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _moduleSummaryTile({
    required String title,
    required String subtitle,
    String? amountText,
    required IconData icon,
    required Color color,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color mutedColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: color, size: 17),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 11,
                      color: mutedColor,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: mutedColor, fontSize: 11),
                ),
                if (amountText != null) ...[
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amountText,
                      style: TextStyle(
                        color: color,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String amountText,
    required IconData icon,
    required Color accentColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color mutedColor,
    required bool isDark,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(icon, color: accentColor, size: 18),
                    ),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 11,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amountText,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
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
