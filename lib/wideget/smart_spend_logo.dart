import 'package:flutter/material.dart';
import '../pages/onboarding/custom_s_logo_painter.dart';
import '../theme/app_theme.dart';

class SmartSpendLogo extends StatelessWidget {
  final double scale;

  const SmartSpendLogo({
    super.key,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final logoColor = isDark
        ? Theme.of(context).colorScheme.primary
        : const Color(0xFF087A3D);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CustomPaint(
            size: Size(34 * scale, 39 * scale),
            painter: CustomSLogoPainter(color: logoColor),
          ),
          SizedBox(width: 2 * scale),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'mart',
                style: TextStyle(
                  fontSize: 15.5 * scale,
                  height: 0.92,
                  fontWeight: FontWeight.w900,
                  color: logoColor,
                  letterSpacing: -0.8 * scale,
                ),
              ),
              Text(
                'pend',
                style: TextStyle(
                  fontSize: 15.5 * scale,
                  height: 0.92,
                  fontWeight: FontWeight.w900,
                  color: logoColor,
                  letterSpacing: -0.8 * scale,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SmartSpendThemeTokens {
  static Color pageBackground(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF111B15) : const Color(0xFFF3F7EF);
  }

  static Color cardSurface(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF202C24) : Colors.white;
  }

  static Color border(BuildContext context) {
    final theme = Theme.of(context);
    return theme.dividerTheme.color ?? AppColors.border;
  }

  static Color muted(BuildContext context) {
    final theme = Theme.of(context);
    return theme.brightness == Brightness.dark
        ? (theme.textTheme.bodyMedium?.color ?? const Color(0xFFB5C8B9))
        : AppColors.mutedText;
  }
}
