import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/transaction_provider.dart';
import '../screens/bank_accounts_screen.dart';
import '../screens/transaction_history_screen.dart';
import '../theme/app_theme.dart';
import 'smart_spend_logo.dart';

/// Shared left-side Navigation Drawer connecting every module in SmartSpend
/// using the Green & White AppTheme.
class SmartSpendDrawer extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onLogoutRequested;
  final bool isLoggingOut;

  const SmartSpendDrawer({
    super.key,
    required this.selectedIndex,
    required this.onSelectPage,
    required this.onLogoutRequested,
    this.isLoggingOut = false,
  });

  // Page indices inside HomePage's IndexedStack:
  // 0: Home, 1: Transactions, 2: Bills, 3: Goals,
  // 4: Analytics & Reports, 5: Warranties, 6: My Profile.
  static const int indexHome = 0;
  static const int indexTransactions = 1;
  static const int indexBills = 2;
  static const int indexGoals = 3;
  static const int indexReports = 4;
  static const int indexWarranties = 5;
  static const int indexProfile = 6;

  void _navigateToTab(BuildContext context, int index) {
    Navigator.of(context).pop();
    if (selectedIndex == index) return;
    onSelectPage(index);
  }

  void _pushScreen(BuildContext context, Widget screen) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  void _showNotificationsSheet(BuildContext context) {
    Navigator.of(context).pop();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Notifications',
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'The dedicated Notifications Center module (notifications_screen.dart) has not been implemented yet.',
              style: TextStyle(
                color: SmartSpendThemeTokens.muted(ctx),
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    Navigator.of(context).pop();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            SmartSpendLogo(scale: 0.78),
            SizedBox(width: 10),
            Text('About'),
          ],
        ),
        content: Text(
          'SmartSpend Personal Finance Manager\nVersion 1.0.0\n\nUnified navigation connecting Dashboard, Transactions, Bank Accounts, Bills, Goals, and Analytics & Reports.',
          style: TextStyle(
            color: SmartSpendThemeTokens.muted(ctx),
            fontSize: 13,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Sign Out?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Are you sure you want to log out of your SmartSpend account?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
              onLogoutRequested();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = SmartSpendThemeTokens.border(context);
    final userName = provider.currentUserName;
    final userEmail = provider.currentUserEmail ?? 'Signed in';
    final photoUrl = provider.currentUserPhotoUrl;
    final initial = userName.isNotEmpty ? userName[0].toUpperCase() : 'U';

    final bgColor = SmartSpendThemeTokens.pageBackground(context);

    return Drawer(
      width: (MediaQuery.of(context).size.width * 0.80)
          .clamp(260.0, 340.0)
          .toDouble(),
      backgroundColor: bgColor,
      child: Material(
        color: bgColor,
        child: SafeArea(
          child: Column(
            children: [
              // 3.1 Profile Header with real Firebase user details
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.white.withValues(alpha: 0.22),
                          backgroundImage:
                              (photoUrl != null && photoUrl.isNotEmpty)
                                  ? NetworkImage(photoUrl)
                                  : null,
                          child: (photoUrl == null || photoUrl.isEmpty)
                              ? Text(
                                  initial,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _navigateToTab(context, indexProfile),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'View Profile',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  children: [
                    const _DrawerSectionTitle('Main Navigation'),
                    _DrawerTile(
                      icon: Icons.home_rounded,
                      label: 'Home',
                      selected: selectedIndex == indexHome,
                      onTap: () => _navigateToTab(context, indexHome),
                    ),
                    _DrawerTile(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Transactions',
                      selected: selectedIndex == indexTransactions,
                      onTap: () => _navigateToTab(context, indexTransactions),
                    ),
                    _DrawerTile(
                      icon: Icons.receipt_long_rounded,
                      label: 'Bills',
                      selected: selectedIndex == indexBills,
                      onTap: () => _navigateToTab(context, indexBills),
                    ),
                    _DrawerTile(
                      icon: Icons.flag_rounded,
                      label: 'Goals',
                      selected: selectedIndex == indexGoals,
                      onTap: () => _navigateToTab(context, indexGoals),
                    ),
                    Divider(color: borderColor, height: 18),
                    _DrawerTile(
                      icon: Icons.account_balance_outlined,
                      label: 'Bank Accounts',
                      onTap: () =>
                          _pushScreen(context, const BankAccountsScreen()),
                    ),
                    _DrawerTile(
                      icon: Icons.history_rounded,
                      label: 'Transaction History',
                      onTap: () => _pushScreen(
                        context,
                        const TransactionHistoryScreen(),
                      ),
                    ),
                    _DrawerTile(
                      icon: Icons.analytics_outlined,
                      label: 'Analytics & Reports',
                      selected: selectedIndex == indexReports,
                      onTap: () => _navigateToTab(context, indexReports),
                    ),
                    Divider(color: borderColor, height: 18),
                    _DrawerTile(
                      icon: Icons.verified_outlined,
                      label: 'Warranties',
                      selected: selectedIndex == indexWarranties,
                      onTap: () => _navigateToTab(context, indexWarranties),
                    ),
                    _DrawerTile(
                      icon: Icons.notifications_none_rounded,
                      label: 'Notifications',
                      onTap: () => _showNotificationsSheet(context),
                    ),
                    Divider(color: borderColor, height: 18),
                    const _DrawerSectionTitle('Account & Settings'),
                    _DrawerTile(
                      icon: Icons.person_outline_rounded,
                      label: 'My Profile',
                      selected: selectedIndex == indexProfile,
                      onTap: () => _navigateToTab(context, indexProfile),
                    ),
                    _DrawerTile(
                      icon: isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      label: isDark ? 'Theme: Light Mode' : 'Theme: Dark Mode',
                      onTap: () => AppTheme.toggleTheme(),
                    ),
                    _DrawerTile(
                      icon: Icons.info_outline_rounded,
                      label: 'About Smart Spend',
                      onTap: () => _showAboutDialog(context),
                    ),
                    const SizedBox(height: 4),
                    _DrawerTile(
                      icon: Icons.logout_rounded,
                      label: isLoggingOut ? 'Signing Out...' : 'Logout',
                      isDestructive: true,
                      onTap: () => _confirmLogout(context),
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerSectionTitle extends StatelessWidget {
  final String text;

  const _DrawerSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: SmartSpendThemeTokens.muted(context),
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool isDestructive;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDestructive
        ? AppColors.error
        : (selected ? AppColors.primary : theme.colorScheme.onSurface);
    final iconColor = isDestructive
        ? AppColors.error
        : (selected ? AppColors.primary : SmartSpendThemeTokens.muted(context));
    final bgColor = selected
        ? (isDark
            ? AppColors.primary.withValues(alpha: 0.2)
            : const Color(0xFFE5F3E9))
        : (isDestructive
            ? AppColors.error.withValues(alpha: 0.06)
            : Colors.transparent);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          dense: true,
          visualDensity: const VisualDensity(vertical: -1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: Icon(icon, color: iconColor, size: 20),
          title: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 13.5,
              fontWeight:
                  selected || isDestructive ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          trailing: selected
              ? Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
