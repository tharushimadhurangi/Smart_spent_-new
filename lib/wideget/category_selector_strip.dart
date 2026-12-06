import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category_model.dart';
import '../providers/transaction_provider.dart';
import '../screens/categories_screen.dart';
import 'smart_spend_logo.dart';

/// Shared horizontal Category selector with an integrated "+" trigger that
/// opens CategoriesScreen so users can create & immediately select custom
/// Income or Expense categories.
class CategorySelectorStrip extends StatelessWidget {
  final bool isIncome;
  final String selectedCategoryId;
  final Color accentColor;
  final ValueChanged<String> onSelected;

  const CategorySelectorStrip({
    super.key,
    required this.isIncome,
    required this.selectedCategoryId,
    required this.accentColor,
    required this.onSelected,
  });

  Future<void> _openCategoriesScreen(BuildContext context) async {
    final selected = await Navigator.of(context).push<TransactionCategory>(
      MaterialPageRoute(
        builder: (_) => CategoriesScreen(
          initialShowIncome: isIncome,
          selectOnTap: true,
        ),
      ),
    );
    if (selected != null &&
        selected.type ==
            (isIncome ? TransactionType.income : TransactionType.expense)) {
      onSelected(selected.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurface;
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);

    final type = isIncome ? TransactionType.income : TransactionType.expense;
    final categories = context.watch<TransactionProvider>().categoriesFor(type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openCategoriesScreen(context),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 15,
                      color: accentColor,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      'Add Category',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length + 1,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              if (index == categories.length) {
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _openCategoriesScreen(context),
                    child: Container(
                      width: 82,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_circle_outline_rounded,
                            size: 23,
                            color: accentColor,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'New',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accentColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final cat = categories[index];
              final selected = cat.id == selectedCategoryId;

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => onSelected(cat.id),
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
                        color: selected ? accentColor : borderColor,
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          cat.icon,
                          size: 23,
                          color: selected ? accentColor : cat.color,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected ? accentColor : textColor,
                            fontSize: 11.5,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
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
      ],
    );
  }
}
