import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/bill_provider.dart';
import '../providers/transaction_provider.dart';
import '../theme/app_theme.dart';
import 'smart_spend_logo.dart';

/// Consistent SmartSpend AppBar used across top-level tabs and secondary screens.
class SmartSpendAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onOpenProfile;
  final bool showBackButton;
  final bool showNotifications;
  final bool showProfileAction;
  final List<Widget>? extraActions;

  const SmartSpendAppBar({
    super.key,
    required this.title,
    this.onOpenMenu,
    this.onOpenProfile,
    this.showBackButton = false,
    this.showNotifications = true,
    this.showProfileAction = true,
    this.extraActions,
  });

  void _showNotificationsSheet(BuildContext context) {
    final billProvider = _tryReadBillProvider(context);
    final upcomingCount = billProvider?.upcomingBills.length ?? 0;
    final overdueCount =
        billProvider?.bills.where((b) => b.isOverdue && !b.isPaid).length ?? 0;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final textColor = Theme.of(ctx).colorScheme.onSurface;
        final mutedColor = SmartSpendThemeTokens.muted(ctx);
        final cardColor = SmartSpendThemeTokens.cardSurface(ctx);
        final borderColor = SmartSpendThemeTokens.border(ctx);

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.notifications_active_outlined,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Notifications',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (overdueCount > 0 || upcomingCount > 0) ...[
                      Text(
                        'Bill Reminders: $upcomingCount upcoming, $overdueCount overdue',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      'Dedicated Notifications Center screen is not implemented yet by the relevant team module.',
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  BillProvider? _tryReadBillProvider(BuildContext context) {
    try {
      return Provider.of<BillProvider>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 4);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = SmartSpendThemeTokens.pageBackground(context);
    final textColor = theme.colorScheme.onSurface;
    final surfaceColor = SmartSpendThemeTokens.cardSurface(context);
    final borderColor = SmartSpendThemeTokens.border(context);
    final provider = context.watch<TransactionProvider>();
    final userName = provider.currentUserName;
    final initial = userName.isNotEmpty ? userName[0].toUpperCase() : 'U';
    final photoUrl = provider.currentUserPhotoUrl;

    return AppBar(
      backgroundColor: bgColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleSpacing: 4,
      leading: showBackButton
          ? IconButton(
              tooltip: 'Back',
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : (onOpenMenu != null
              ? IconButton(
                  tooltip: 'Open Menu',
                  icon: Icon(Icons.menu_rounded, color: textColor),
                  onPressed: onOpenMenu,
                )
              : null),
      title: Row(
        children: [
          const SmartSpendLogo(scale: 0.78),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (extraActions != null) ...extraActions!,
        if (showNotifications)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              tooltip: 'Notifications',
              onPressed: () => _showNotificationsSheet(context),
              icon: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: borderColor),
                ),
                child: Icon(
                  Icons.notifications_none_rounded,
                  color: textColor,
                  size: 20,
                ),
              ),
            ),
          ),
        if (showProfileAction && onOpenProfile != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: onOpenProfile,
              child: Tooltip(
                message: 'My Profile',
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                      ? NetworkImage(photoUrl)
                      : null,
                  child: (photoUrl == null || photoUrl.isEmpty)
                      ? Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
