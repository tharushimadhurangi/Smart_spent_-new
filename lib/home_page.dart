import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'theme/app_theme.dart';

import 'tabs/dashboard_tab.dart';
import 'tabs/incomes_tab.dart';
import 'tabs/expenses_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/bills_tab.dart';

import 'wideget/custom_bottom_nav.dart';
import 'profile_tab.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;

  bool isLoggingOut = false;

  late final List<Widget> pages;

  static const List<String> pageNames = [
    'Dashboard',
    'Income',
    'Expenses',
    'Reports',
    'Bills',
    'Goals',
    'Warranty',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();

    debugPrint('Updated HomePage initialized');

    pages = [
      // Index 0 - Dashboard
      DashboardTab(
        onNavigateTab: navigateToTab,
      ),

      // Index 1 - Income
      IncomesTab(
        onNavigateBack: () => navigateToTab(0),
      ),

      // Index 2 - Expenses
      ExpensesTab(
        onNavigateBack: () => navigateToTab(0),
      ),

      // Index 3 - Reports
      const ReportsTab(),

      // Index 4 - Bills
      const BillsTab(),

      // Index 5 - Goals
      const PlaceholderTab(
        title: 'Goals',
        icon: Icons.flag_outlined,
      ),

      // Index 6 - Warranty
      const PlaceholderTab(
        title: 'Warranty',
        icon: Icons.verified_outlined,
      ),

      // Index 7 - Profile
      const ProfileTab(),
    ];

    debugPrint('Total pages: ${pages.length}');
  }

  // =====================================
  // NAVIGATION FUNCTION
  // =====================================

  void navigateToTab(int index) {
    debugPrint('HomePage received index: $index');

    if (index < 0 || index >= pages.length) {
      debugPrint('Invalid navigation index: $index');
      return;
    }

    if (!mounted) return;

    setState(() {
      selectedIndex = index;
    });

    debugPrint('Opening page: ${pageNames[index]}');

    if (index == 4) {
      debugPrint('BillsTab selected successfully');
    }
  }

  // =====================================
  // FIREBASE LOGOUT
  // =====================================

  Future<void> logout() async {
    if (isLoggingOut) return;

    setState(() {
      isLoggingOut = true;
    });

    try {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/',
        (route) => false,
      );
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

  // =====================================
  // MAIN UI
  // =====================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // =========================
            // HEADER
            // =========================

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isLoggingOut)
                    const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFF65AD42),
                      ),
                    )
                  else
                    IconButton(
                      tooltip: 'Logout',
                      onPressed: logout,
                      icon: Icon(
                        Icons.logout_rounded,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                ],
              ),
            ),

            // =========================
            // DISPLAY SELECTED PAGE
            // =========================

            Expanded(
              child: IndexedStack(
                index: selectedIndex,
                children: pages,
              ),
            ),
          ],
        ),
      ),

      // =================================
      // BOTTOM NAVIGATION
      // =================================

      bottomNavigationBar: CustomBottomNav(
        selectedIndex: selectedIndex,
        onItemSelected: (index) {
          debugPrint('Bottom navigation clicked: $index');

          navigateToTab(index);
        },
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

  const PlaceholderTab({
    super.key,
    required this.title,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 85,
              width: 85,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(
                  alpha: 0.12,
                ),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Icon(
                icon,
                size: 42,
                color: AppColors.primary,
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
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
