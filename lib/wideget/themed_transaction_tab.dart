import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/transaction_provider.dart';
import '../screens/edit_transaction_screen.dart';
import '../theme/app_theme.dart';
import 'bank_account_selector.dart';
import 'smart_spend_logo.dart';
import 'transaction_detail_sheet.dart';

/// Shared modern Income / Expense tab screen for Member 02, strictly styled in
/// SmartSpend's Green & White AppTheme.
class ThemedTransactionTab extends StatefulWidget {
  final bool isIncome;
  final VoidCallback? onNavigateBack;
  final VoidCallback? onAddPressed;

  const ThemedTransactionTab({
    super.key,
    required this.isIncome,
    this.onNavigateBack,
    this.onAddPressed,
  });

  @override
  State<ThemedTransactionTab> createState() => _ThemedTransactionTabState();
}

class _ThemedTransactionTabState extends State<ThemedTransactionTab> {
  bool _hideTotal = false;
  String _selectedCategoryId = 'all';

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final mutedColor = SmartSpendThemeTokens.muted(context);
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);

    final accentColor = widget.isIncome ? AppColors.primary : AppColors.error;
    final categories = widget.isIncome
        ? TransactionCategory.incomeCategories
        : TransactionCategory.expenseCategories;

    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        final allEntries = widget.isIncome
            ? provider.incomeTransactions
            : provider.expenseTransactions;
        final totalAmount =
            widget.isIncome ? provider.totalIncome : provider.totalExpenses;

        final entries = _selectedCategoryId == 'all'
            ? allEntries
            : allEntries
                .where((item) => item.categoryId == _selectedCategoryId)
                .toList();

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Bar with Back + SmartSpendLogo on LEFT (matching Dashboard)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                  child: Row(
                    children: [
                      if (widget.onNavigateBack != null) ...[
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: widget.onNavigateBack,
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
                      ],
                      const SmartSpendLogo(scale: 0.92),
                    ],
                  ),
                ),

                // Title Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isIncome ? 'Income' : 'Expenses',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        widget.isIncome
                            ? 'Track your earnings & bank credits'
                            : 'Monitor your spending & accounts',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

                // Hero Summary Banner
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: widget.isIncome
                          ? AppTheme.primaryGradient
                          : const LinearGradient(
                              colors: [AppColors.error, Color(0xFFB91C1C)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.24),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -18,
                          top: -18,
                          child: Container(
                            width: 95,
                            height: 95,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        widget.isIncome
                                            ? Icons.south_west_rounded
                                            : Icons.north_east_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      widget.isIncome
                                          ? 'Total Income'
                                          : 'Total Expenses',
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.9),
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    _hideTotal
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.white.withValues(alpha: 0.9),
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _hideTotal = !_hideTotal;
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _hideTotal
                                  ? 'Rs ••••••••'
                                  : TransactionItem.formatCurrency(totalAmount),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${allEntries.length} ${allEntries.length == 1 ? 'record' : 'records'}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'LKR Account Ledger',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.92),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Category Filter Pills
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      _buildCategoryChip(
                        id: 'all',
                        label: 'All',
                        icon: Icons.grid_view_rounded,
                        accentColor: accentColor,
                        surfaceColor: surfaceColor,
                        borderColor: borderColor,
                        textColor: textColor,
                      ),
                      const SizedBox(width: 8),
                      ...categories.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _buildCategoryChip(
                            id: cat.id,
                            label: cat.name,
                            icon: cat.icon,
                            accentColor: accentColor,
                            surfaceColor: surfaceColor,
                            borderColor: borderColor,
                            textColor: textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Section Title
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.isIncome ? 'Income Entries' : 'Expense Entries',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${entries.length} shown',
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Entries List
                Expanded(
                  child: entries.isEmpty
                      ? _buildEmptyState(
                          textColor: textColor,
                          mutedColor: mutedColor,
                          accentColor: accentColor,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 2, 20, 100),
                          itemCount: entries.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = entries[index];
                            return _buildEntryCard(
                              item: item,
                              accentColor: accentColor,
                              surfaceColor: surfaceColor,
                              borderColor: borderColor,
                              textColor: textColor,
                              mutedColor: mutedColor,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: widget.isIncome ? 'add_income_fab' : 'add_expense_fab',
            onPressed: widget.onAddPressed,
            backgroundColor: accentColor,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: Text(
              widget.isIncome ? 'Add Income' : 'Add Expense',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategoryChip({
    required String id,
    required String label,
    required IconData icon,
    required Color accentColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
  }) {
    final selected = _selectedCategoryId == id;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          setState(() {
            _selectedCategoryId = id;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? accentColor : surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? accentColor : borderColor,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? Colors.white : accentColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntryCard({
    required TransactionItem item,
    required Color accentColor,
    required Color surfaceColor,
    required Color borderColor,
    required Color textColor,
    required Color mutedColor,
  }) {
    final category = item.category;
    final accountLabel = BankAccountOptions.resolveInitial(item.paymentMethod);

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
          onTap: () => TransactionDetailSheet.show(context, item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(category.icon, color: category.color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                        '${category.name} • ${item.formattedDate}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              BankAccountOptions.iconFor(accountLabel),
                              size: 11,
                              color: accentColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              accountLabel,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.formattedAmount,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                EditTransactionScreen(transaction: item),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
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
                                fontWeight: FontWeight.w600,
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
  }

  Widget _buildEmptyState({
    required Color textColor,
    required Color mutedColor,
    required Color accentColor,
  }) {
    final isFiltered = _selectedCategoryId != 'all';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.isIncome
                    ? Icons.account_balance_wallet_outlined
                    : Icons.receipt_long_outlined,
                color: accentColor,
                size: 36,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isFiltered
                  ? 'No entries in this category'
                  : (widget.isIncome
                      ? 'No income entries yet'
                      : 'No expense entries yet'),
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isFiltered
                  ? 'Select "All" above or add a new transaction'
                  : 'Tap Add below to record your first ${widget.isIncome ? 'income' : 'expense'}',
              textAlign: TextAlign.center,
              style: TextStyle(color: mutedColor, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}
