import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import '../wideget/bank_account_selector.dart';
import '../wideget/smart_spend_logo.dart';
import '../wideget/transaction_detail_sheet.dart';
import 'edit_transaction_screen.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  String _filterType = 'all'; // 'all', 'income', 'expense'
  TimePeriodFilter _selectedPeriod = TimePeriodFilter.allTime;
  final _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _periodLabel(TimePeriodFilter period) {
    switch (period) {
      case TimePeriodFilter.today:
        return 'Today';
      case TimePeriodFilter.thisWeek:
        return 'This Week';
      case TimePeriodFilter.thisMonth:
        return 'This Month';
      case TimePeriodFilter.allTime:
        return 'All Dates';
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = SmartSpendThemeTokens.muted(context);
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);

    return Scaffold(
      backgroundColor: SmartSpendThemeTokens.pageBackground(context),
      body: SafeArea(
        child: Consumer<TransactionProvider>(
          builder: (context, provider, _) {
            final query = _searchController.text.trim().toLowerCase();
            final periodFiltered = provider.filterByPeriod(
              provider.transactions,
              _selectedPeriod,
            );

            final filtered = periodFiltered.where((item) {
              if (_filterType == 'income' &&
                  item.type != TransactionType.income) {
                return false;
              }
              if (_filterType == 'expense' &&
                  item.type != TransactionType.expense) {
                return false;
              }
              if (query.isNotEmpty) {
                return item.title.toLowerCase().contains(query) ||
                    item.category.name.toLowerCase().contains(query) ||
                    item.paymentMethod.toLowerCase().contains(query);
              }
              return true;
            }).toList();

            return Column(
              children: [
                // Top Bar: Back + SmartSpendLogo on LEFT, Search on RIGHT
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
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
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            setState(() {
                              _isSearching = !_isSearching;
                              if (!_isSearching) _searchController.clear();
                            });
                          },
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: borderColor),
                            ),
                            child: Icon(
                              _isSearching
                                  ? Icons.close_rounded
                                  : Icons.search_rounded,
                              size: 20,
                              color: textColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Transaction History',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),

                if (_isSearching)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(color: textColor, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Search title, category, or bank account...',
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: mutedColor,
                        ),
                      ),
                    ),
                  ),

                // Type Filter Pills
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      _buildTypeChip(
                        'all',
                        'All (${provider.transactions.length})',
                        surfaceColor,
                        borderColor,
                        textColor,
                      ),
                      const SizedBox(width: 8),
                      _buildTypeChip(
                        'income',
                        'Income',
                        surfaceColor,
                        borderColor,
                        textColor,
                      ),
                      const SizedBox(width: 8),
                      _buildTypeChip(
                        'expense',
                        'Expense',
                        surfaceColor,
                        borderColor,
                        textColor,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Date Filter Strip (All Dates / Today / This Week / This Month)
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: TimePeriodFilter.values.map((period) {
                      final selected = _selectedPeriod == period;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => setState(() {
                              _selectedPeriod = period;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primary.withValues(alpha: 0.14)
                                    : surfaceColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : borderColor,
                                ),
                              ),
                              child: Text(
                                _periodLabel(period),
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.primary
                                      : textColor,
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 12),

                // Transaction List
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 46,
                                  color: mutedColor,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No matching transactions',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Try clearing filters or add a new transaction',
                                  style: TextStyle(
                                    color: mutedColor,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          itemCount: filtered.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            final isIncome =
                                item.type == TransactionType.income;
                            final itemColor =
                                isIncome ? AppColors.success : AppColors.error;
                            final cat = item.category;
                            final account = BankAccountOptions.resolveInitial(
                              item.paymentMethod,
                            );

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
                                  onTap: () => TransactionDetailSheet.show(
                                    context,
                                    item,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: cat.color
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Icon(
                                            cat.icon,
                                            color: cat.color,
                                            size: 22,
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
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: textColor,
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${cat.name} • ${item.formattedDate}',
                                                style: TextStyle(
                                                  color: mutedColor,
                                                  fontSize: 11.5,
                                                ),
                                              ),
                                              if (account.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: itemColor.withValues(
                                                      alpha: 0.1,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        BankAccountOptions
                                                            .iconFor(account),
                                                        size: 11,
                                                        color: itemColor,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        account,
                                                        style: TextStyle(
                                                          color: itemColor,
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              item.formattedAmount,
                                              style: TextStyle(
                                                color: itemColor,
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              onTap: () {
                                                Navigator.of(context).push(
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        EditTransactionScreen(
                                                      transaction: item,
                                                    ),
                                                  ),
                                                );
                                              },
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 2,
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.edit_outlined,
                                                      size: 13,
                                                      color: mutedColor,
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Text(
                                                      'Edit',
                                                      style: TextStyle(
                                                        color: mutedColor,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTypeChip(
    String value,
    String label,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
  ) {
    final selected = _filterType == value;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() {
            _filterType = value;
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppColors.primary : borderColor,
              ),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : textColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
