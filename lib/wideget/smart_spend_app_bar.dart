import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../screens/notifications_screen.dart';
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

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NotificationsScreen(),
      ),
    );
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
    final unreadCount = provider.unreadNotificationCount;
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
              onPressed: () => _openNotifications(context),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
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
                  if (unreadCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: bgColor, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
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
