import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'smart_spend_logo.dart';

class CustomBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  const CustomBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  // Main 4 Bottom Navigation tabs (Home, Income, Expense, Profile)
  static const List<IconData> icons = [
    Icons.home_rounded, // 0 Home
    Icons.bar_chart_rounded, // 1 Income
    Icons.remove_circle_outline_rounded, // 2 Expense
    Icons.person_outline_rounded, // 3 Profile
  ];

  static const List<String> labels = [
    'Home',
    'Income',
    'Expense',
    'Profile',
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
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 5, 14, 12),
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: navColor,
          borderRadius: BorderRadius.circular(50),
          border: Border.all(
            color: borderColor,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: isDark ? 0.22 : 0.06,
              ),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: List.generate(labels.length, (index) {
            final isSelected = selectedIndex == index;

            return Expanded(
              flex: isSelected ? 2 : 1,
              child: GestureDetector(
                onTap: () => onItemSelected(index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? selectedBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(45),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icons[index],
                        size: 23,
                        color: isSelected ? activeColor : inactiveColor,
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labels[index],
                          style: TextStyle(
                            color: isSelected ? activeColor : inactiveColor,
                            fontSize: 10.5,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        height: 3.5,
                        width: isSelected ? 28 : 0,
                        decoration: BoxDecoration(
                          color: isDark
                              ? theme.colorScheme.secondary
                              : AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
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
