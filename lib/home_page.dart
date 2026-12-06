import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'profile_tab.dart';
import 'screens/reports_screen.dart';
import 'tabs/bills_tab.dart';
import 'tabs/dashboard_tab.dart';
import 'tabs/goals_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/transactions_tab.dart';
import 'theme/app_theme.dart';
import 'wideget/custom_bottom_nav.dart';
import 'wideget/smart_spend_app_bar.dart';
import 'wideget/smart_spend_drawer.dart';
import 'wideget/smart_spend_logo.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ValueNotifier<int> _transactionsSegment = ValueNotifier<int>(0);
  final ValueNotifier<List<Map<String, dynamic>>> _liveBills =
      ValueNotifier<List<Map<String, dynamic>>>(const []);

  int selectedIndex = SmartSpendDrawer.indexHome;
  bool isLoggingOut = false;

  late final List<Widget> pages;

  static const List<String> _pageTitles = [
    'Home',
    'Transactions',
    'Bills',
    'Goals',
    'Analytics & Reports',
    'Warranties',
    'My Profile',
  ];

  @override
  void initState() {
    super.initState();

    pages = [
      // 0 - Home (Dashboard)
      DashboardTab(
        onNavigateTab: _selectTab,
        onOpenIncome: () => _openTransactionsSegment(0),
        onOpenExpense: () => _openTransactionsSegment(1),
        liveBillsNotifier: _liveBills,
      ),

      // 1 - Transactions (Income | Expenses)
      TransactionsTab(segmentNotifier: _transactionsSegment),

      // 2 - Bills
      BillsTab(
        onBillsUpdated: (updated) {
          _liveBills.value = updated;
        },
      ),

      // 3 - Goals (safe ElevatedButton minimumSize override because GoalsTab places ElevatedButton.icon in an unbounded Row)
      Builder(
        builder: (context) {
          final baseTheme = Theme.of(context);
          final baseStyle = baseTheme.elevatedButtonTheme.style;
          return Theme(
            data: baseTheme.copyWith(
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: (baseStyle ?? const ButtonStyle()).copyWith(
                  minimumSize: const WidgetStatePropertyAll(Size.zero),
                ),
              ),
            ),
            child: const GoalsTab(),
          );
        },
      ),

      // 4 - Analytics & Reports (from Drawer / Dashboard)
      const ReportsTab(),

      // 5 - Warranties (unimplemented stub notice)
      const PlaceholderTab(
        title: 'Warranties',
        icon: Icons.verified_outlined,
        showAppBar: false,
      ),

      // 6 - My Profile
      ProfileTab(
        showHeader: false,
        onLogout: logout,
      ),
    ];
  }

  @override
  void dispose() {
    _transactionsSegment.dispose();
    _liveBills.dispose();
    super.dispose();
  }

  void _openMenuDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _selectTab(int index) {
    if (!mounted) return;
    if (index < 0 || index >= pages.length) return;
    if (selectedIndex == index) return;

    setState(() {
      selectedIndex = index;
    });
  }

  void _openTransactionsSegment(int segment) {
    _transactionsSegment.value = segment;
    _selectTab(SmartSpendDrawer.indexTransactions);
  }

  Future<void> logout() async {
    if (isLoggingOut) return;

    setState(() {
      isLoggingOut = true;
    });

    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      }
      // AuthGate automatically returns to LoginPage on auth state change.
    } catch (e) {
      debugPrint('Logout error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logout failed. Please try again.'),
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

  @override
  Widget build(BuildContext context) {
    final bgColor = SmartSpendThemeTokens.pageBackground(context);
    final bottomIndex = selectedIndex < 4 ? selectedIndex : -1;
    final currentTitle = _pageTitles[selectedIndex];

    return PopScope(
      canPop: selectedIndex == SmartSpendDrawer.indexHome,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.of(context).pop();
          return;
        }
        if (selectedIndex != SmartSpendDrawer.indexHome) {
          _selectTab(SmartSpendDrawer.indexHome);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: bgColor,
        appBar: SmartSpendAppBar(
          title: currentTitle,
          onOpenMenu: _openMenuDrawer,
          onOpenProfile: () => _selectTab(SmartSpendDrawer.indexProfile),
          extraActions: selectedIndex == SmartSpendDrawer.indexReports
              ? [
                  IconButton(
                    tooltip: 'Export Monthly Report (PDF / CSV)',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ReportsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                ]
              : null,
        ),
        drawer: SmartSpendDrawer(
          selectedIndex: selectedIndex,
          onSelectPage: _selectTab,
          onLogoutRequested: logout,
          isLoggingOut: isLoggingOut,
        ),
        body: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),
        bottomNavigationBar: CustomBottomNav(
          selectedIndex: bottomIndex,
          onItemSelected: _selectTab,
        ),
      ),
    );
  }
}

/// Honest placeholder view for modules whose screen files are not yet
/// implemented (e.g., Warranties).
class PlaceholderTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback? onOpenMenu;
  final bool showAppBar;

  const PlaceholderTab({
    super.key,
    required this.title,
    required this.icon,
    this.onOpenMenu,
    this.showAppBar = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: SmartSpendThemeTokens.pageBackground(context),
      appBar: showAppBar
          ? SmartSpendAppBar(
              title: title,
              onOpenMenu: onOpenMenu,
              showNotifications: false,
              showProfileAction: false,
            )
          : null,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 85,
                width: 85,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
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
                '$title Module',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Not yet implemented by the relevant team module.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: SmartSpendThemeTokens.muted(context),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
