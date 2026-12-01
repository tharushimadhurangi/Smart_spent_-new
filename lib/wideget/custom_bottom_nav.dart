import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CustomBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  const CustomBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  // 8 Navigation Icons
  static const List<IconData> icons = [
    Icons.home_rounded,
    Icons.bar_chart_rounded,
    Icons.remove_circle_outline_rounded,
    Icons.insert_chart_outlined_rounded,
    Icons.receipt_long_rounded,
    Icons.track_changes_rounded,
    Icons.verified_user_outlined,
    Icons.person_outline_rounded,
  ];

  // 8 Navigation Labels
  static const List<String> labels = [
    'Dashboard',
    'Income',
    'Expense',
    'Reports',
    'Bills',
    'Goals',
    'Warranty',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color navColor = isDark ? const Color(0xFF193526) : Colors.white;

    final Color selectedBg =
        isDark ? const Color(0xFF28563A) : const Color(0xFFE5F3E9);

    final Color activeColor =
        isDark ? const Color(0xFF81C995) : AppColors.primary;

    final Color inactiveColor =
        isDark ? const Color(0xFFB5C8B9) : const Color(0xFF89968D);

    final Color borderColor =
        isDark ? const Color(0xFF345440) : AppColors.border;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 5, 10, 12),
        padding: const EdgeInsets.symmetric(
          horizontal: 5,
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
                alpha: isDark ? 0.15 : 0.06,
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
                    horizontal: 2,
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
                      const SizedBox(height: 5),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labels[index],
                          style: TextStyle(
                            color: isSelected ? activeColor : inactiveColor,
                            fontSize: 10,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        height: 4,
                        width: isSelected ? 30 : 0,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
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
