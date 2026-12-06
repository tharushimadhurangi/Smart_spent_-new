import 'package:flutter/material.dart';
import 'smart_spend_logo.dart';

class CustomBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  const CustomBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  // Main 4 Bottom Navigation tabs: Home, Transactions, Bills, Goals
  static const List<IconData> icons = [
    Icons.home_rounded, // 0 Home
    Icons.swap_horiz_rounded, // 1 Transactions
    Icons.receipt_long_rounded, // 2 Bills
    Icons.flag_rounded, // 3 Goals
  ];

  static const List<String> labels = [
    'Home',
    'Transactions',
    'Bills',
    'Goals',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color navColor = isDark
        ? theme.colorScheme.surface
        : (theme.navigationBarTheme.backgroundColor ?? Colors.white);
    final Color selectedBg = isDark
        ? theme.colorScheme.primary.withValues(alpha: 0.22)
        : (theme.navigationBarTheme.indicatorColor ?? const Color(0xFFE5F3E9));
    final Color activeColor = theme.colorScheme.primary;
    final Color inactiveColor = SmartSpendThemeTokens.muted(context);
    final Color borderColor = SmartSpendThemeTokens.border(context);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: navColor,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: borderColor, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: List.generate(labels.length, (index) {
            final isSelected = selectedIndex == index;

            return Expanded(
              child: GestureDetector(
                onTap: () => onItemSelected(index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? selectedBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icons[index],
                        size: 21,
                        color: isSelected ? activeColor : inactiveColor,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        labels[index],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isSelected ? activeColor : inactiveColor,
                          fontSize: 11,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
