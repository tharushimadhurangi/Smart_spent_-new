import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/transaction_provider.dart';
import 'screens/bank_accounts_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/transaction_history_screen.dart';

import 'tabs/bills_tab.dart';
import 'tabs/dashboard_tab.dart';
import 'tabs/expenses_tab.dart';
import 'tabs/incomes_tab.dart';
import 'profile_tab.dart';
import 'tabs/reports_tab.dart';

import 'theme/app_theme.dart';
import 'wideget/custom_bottom_nav.dart';
import 'wideget/smart_spend_logo.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey =
      GlobalKey<ScaffoldState>();

  int selectedIndex = 0;

  bool isLoggingOut = false;

  late final List<Widget> pages;

  @override
  void initState() {
    super.initState();

    debugPrint('Updated HomePage initialized');

    pages = [
      // Index 0 - Dashboard
      DashboardTab(
        onNavigateTab: _selectTab,
      ),

      // Index 1 - Income
      IncomesTab(
        onNavigateBack: () => _selectTab(0),
      ),

      // Index 2 - Expenses
      ExpensesTab(
        onNavigateBack: () => _selectTab(0),
      ),

      // Index 3 - Profile
      const ProfileTab(),

      // Index 4 - Reports
      _MenuTabWrapper(
        title: 'Reports',
        onOpenMenu: _openMenuDrawer,
        child: const ReportsTab(),
      ),

      // Index 5 - Bills
      _MenuTabWrapper(
        title: 'Bills',
        onOpenMenu: _openMenuDrawer,
        child: const BillsTab(),
      ),

      // Index 6 - Goals
      PlaceholderTab(
        title: 'Goals',
        icon: Icons.flag_outlined,
        onOpenMenu: _openMenuDrawer,
      ),

      // Index 7 - Warranty
      PlaceholderTab(
        title: 'Warranty',
        icon: Icons.verified_outlined,
        onOpenMenu: _openMenuDrawer,
      ),
    ];

    debugPrint('Total pages: ${pages.length}');
  }

  void _openMenuDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _selectTab(int index) {
    if (index < 0 || index >= pages.length) return;

    setState(() {
      selectedIndex = index;
    });
  }

  // Firebase Logout Function
  Future<void> logout() async {
    if (isLoggingOut) return;

    setState(() {
      isLoggingOut = true;
    });

    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      }

      // AuthGate automatically displays LoginPage.
    } catch (e) {
      debugPrint('Logout error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Logout failed. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoggingOut = false;
        });
      }
    }
  }

  Widget _buildSideMenuDrawer(BuildContext context) {
    final provider = context.watch<TransactionProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.colorScheme.onSurface;
    final mutedColor = SmartSpendThemeTokens.muted(context);
    final borderColor = SmartSpendThemeTokens.border(context);
    final cardSurface = SmartSpendThemeTokens.cardSurface(context);

    // Income & Expense are in Bottom Navigation.
    // Side Menu holds Home + secondary modules.
    final mainMenuItems = [
      (0, 'Home', Icons.home_outlined),
      (4, 'Reports', Icons.insert_chart_outlined_rounded),
      (5, 'Bills', Icons.receipt_long_rounded),
      (6, 'Goals', Icons.flag_outlined),
      (7, 'Warranty', Icons.verified_outlined),
    ];

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.78,
      backgroundColor: theme.scaffoldBackgroundColor,
      child: Material(
        color: theme.scaffoldBackgroundColor,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(
                color: borderColor,
                width: 1,
              ),
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Brand Header
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SmartSpendLogo(scale: 1.05),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  child: Divider(
                    color: borderColor,
                    height: 1,
                  ),
                ),

                const SizedBox(height: 10),

                // Menu Items
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                    ),
                    children: [
                      ...mainMenuItems.map((item) {
                        final isSelected =
                            selectedIndex == item.$1;

                        return _DrawerNavItem(
                          icon: item.$3,
                          label: item.$2,
                          isSelected: isSelected,
                          onTap: () {
                            Navigator.pop(context);
                            _selectTab(item.$1);
                          },
                        );
                      }),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 6,
                        ),
                        child: Divider(
                          color: borderColor,
                          height: 1,
                        ),
                      ),
<<<<<<< HEAD
=======

                      // Bank Accounts
>>>>>>> 282b482c92b0bde8ed4bc94d01345528260e2a58
                      _DrawerUtilityItem(
                        icon: Icons.account_balance_outlined,
                        label: 'Bank Accounts',
                        onTap: () {
                          Navigator.pop(context);

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const BankAccountsScreen(),
                            ),
                          );
                        },
                      ),

                      // Transaction History
                      _DrawerUtilityItem(
                        icon: Icons.history_rounded,
                        label: 'Transaction History',
                        onTap: () {
                          Navigator.pop(context);

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const TransactionHistoryScreen(),
                            ),
                          );
                        },
                      ),

                      // Categories
                      _DrawerUtilityItem(
                        icon: Icons.category_outlined,
                        label: 'Categories',
                        onTap: () {
                          Navigator.pop(context);

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const CategoriesScreen(),
                            ),
                          );
                        },
                      ),

                      // Theme Toggle
                      _DrawerUtilityItem(
                        icon: isDark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        label: isDark
                            ? 'Light Mode'
                            : 'Dark Mode',
                        onTap: () {
                          AppTheme.toggleTheme();
                        },
                      ),
                    ],
                  ),
                ),

                // Sign Out Card
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    8,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: cardSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: borderColor,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sign Out',
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 2),

                              Text(
                                provider.currentUserEmail ??
                                    provider.currentUserName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: mutedColor,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            logout();
                          },
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(
                                alpha: 0.14,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: isLoggingOut
                                ? const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.error,
                                    ),
                                  )
                                : const Icon(
                                    Icons.logout_rounded,
                                    color: AppColors.error,
                                    size: 19,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(
                    bottom: 10,
                    top: 4,
                  ),
                  child: Text(
                    'Powered by SmartSpend',
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final bottomIndex =
        selectedIndex < 4 ? selectedIndex : -1;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: theme.scaffoldBackgroundColor,
      drawer: _buildSideMenuDrawer(context),

      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),

      bottomNavigationBar: CustomBottomNav(
        selectedIndex: bottomIndex,
        onItemSelected: _selectTab,
      ),
    );
  }
}

// =====================================
// MENU TAB WRAPPER
// =====================================

class _MenuTabWrapper extends StatelessWidget {
  final String title;
  final VoidCallback onOpenMenu;
  final Widget child;

  const _MenuTabWrapper({
    required this.title,
    required this.onOpenMenu,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          onPressed: onOpenMenu,
        ),
        title: Row(
          children: [
            const SmartSpendLogo(scale: 0.85),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: child,
    );
  }
}

// =====================================
// DRAWER NAVIGATION ITEM
// =====================================

class _DrawerNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DrawerNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    final textColor = theme.colorScheme.onSurface;
    final mutedColor =
        SmartSpendThemeTokens.muted(context);

    final activeBg = isDark
        ? theme.colorScheme.primary.withValues(
            alpha: 0.22,
          )
        : (theme.navigationBarTheme.indicatorColor ??
            const Color(0xFFE5F3E9));

    final activeColor = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: isSelected
            ? activeBg
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          dense: true,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 2,
          ),
          leading: Icon(
            icon,
            color: isSelected
                ? activeColor
                : mutedColor,
            size: 21,
          ),
          title: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? activeColor
                  : textColor,
              fontSize: 14,
              fontWeight: isSelected
                  ? FontWeight.bold
                  : FontWeight.w500,
            ),
          ),
          trailing: isSelected
              ? Container(
                  width: 3.5,
                  height: 22,
                  decoration: BoxDecoration(
                    color: activeColor,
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

// =====================================
// DRAWER UTILITY ITEM
// =====================================

class _DrawerUtilityItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DrawerUtilityItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final mutedColor =
        SmartSpendThemeTokens.muted(context);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 2,
        ),
        leading: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(
              alpha: 0.12,
            ),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: theme.colorScheme.primary,
            size: 18,
          ),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
<<<<<<< HEAD
        trailing:
            Icon(Icons.chevron_right_rounded, color: mutedColor, size: 18),
=======
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: mutedColor,
          size: 18,
        ),
>>>>>>> 282b482c92b0bde8ed4bc94d01345528260e2a58
        onTap: onTap,
      ),
    );
  }
}

// =====================================
// PLACEHOLDER PAGES
// =====================================

class PlaceholderTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback? onOpenMenu;

  const PlaceholderTab({
    super.key,
    required this.title,
    required this.icon,
    this.onOpenMenu,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 4,
        leading: onOpenMenu != null
            ? IconButton(
                icon: const Icon(Icons.menu_rounded),
                onPressed: onOpenMenu,
              )
            : null,
        title: Row(
          children: [
            const SmartSpendLogo(scale: 0.85),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 85,
              width: 85,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(
                  alpha: 0.12,
                ),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Icon(
                icon,
                size: 42,
                color: theme.colorScheme.primary,
              ),
            ),

            const SizedBox(height: 20),

            Text(
              '$title Page',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Coming Soon',
              style: TextStyle(
                color: SmartSpendThemeTokens.muted(context),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}