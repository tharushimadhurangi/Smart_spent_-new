import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'tabs/warranties_tab.dart';

// Providers
import 'providers/bill_provider.dart';
import 'providers/transaction_provider.dart';

// Tabs
import 'tabs/profile_tab.dart';
import 'tabs/bills_tab.dart';
import 'tabs/dashboard_tab.dart';
import 'tabs/goals_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/transactions_tab.dart';

// Theme
import 'theme/app_theme.dart';

// Widgets
import 'wideget/custom_bottom_nav.dart';
import 'wideget/smart_spend_app_bar.dart';
import 'wideget/smart_spend_drawer.dart';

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

  BillProvider? _billProvider;

  bool _billSyncScheduled = false;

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

  // ==========================================
  // INITIALIZE PAGES
  // ==========================================

  @override
  void initState() {
    super.initState();

    pages = [
      // 0 - Dashboard
      DashboardTab(
        onNavigateTab: _selectTab,
        onOpenIncome: () => _openTransactionsSegment(0),
        onOpenExpense: () => _openTransactionsSegment(1),
        liveBillsNotifier: _liveBills,
      ),

      // 1 - Transactions
      TransactionsTab(
        segmentNotifier: _transactionsSegment,
      ),

      // 2 - Bills
      const BillsTab(),

      // 3 - Goals
      Builder(
        builder: (context) {
          final baseTheme = Theme.of(context);

          final baseStyle = baseTheme.elevatedButtonTheme.style;

          return Theme(
            data: baseTheme.copyWith(
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: (baseStyle ?? const ButtonStyle()).copyWith(
                  minimumSize: const WidgetStatePropertyAll(
                    Size.zero,
                  ),
                ),
              ),
            ),
            child: const GoalsTab(),
          );
        },
      ),

      // 4 - Analytics and Reports
      const ReportsTab(),

      // 5 - Warranties
      const PlaceholderTab(
        title: 'Warranties',
        icon: Icons.verified_outlined,
        showAppBar: false,
      ),

      // 6 - Profile
      const ProfileTab(),
    ];
  }

  // ==========================================
  // CONNECT BILL PROVIDER
  // ==========================================

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final provider = Provider.of<BillProvider>(context);

    if (!identical(_billProvider, provider)) {
      _billProvider?.removeListener(
        _scheduleBillSync,
      );

      _billProvider = provider;

      provider.addListener(
        _scheduleBillSync,
      );

      _scheduleBillSync();
    }
  }

  // ==========================================
  // SCHEDULE SAFE BILL SYNCHRONIZATION
  // ==========================================

  void _scheduleBillSync() {
    if (!mounted || _billSyncScheduled) {
      return;
    }

    _billSyncScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _billSyncScheduled = false;

      if (!mounted) {
        return;
      }

      _syncLiveBills();
    });

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  // ==========================================
  // REAL-TIME BILL SYNCHRONIZATION
  // ==========================================

  void _syncLiveBills() {
    if (!mounted) {
      return;
    }

    final provider = _billProvider;

    if (provider == null) {
      return;
    }

    final updatedBills = provider.bills.map((bill) {
      return <String, dynamic>{
        ...bill.toMap(),

        'id': bill.id,

        'name': bill.name,

        'category': bill.category,

        // Currency amount
        'amount': bill.amount.toDouble(),

        'dueDate': bill.dueDate,

        'repeat': bill.repeat,

        'reminder': bill.reminder,

        'notes': bill.notes,

        'paid': bill.isPaid,

        'isPaid': bill.isPaid,

        'paidDate': bill.paidDate,

        'paidAccount': bill.paymentMethod,

        'paymentMethod': bill.paymentMethod,

        'expenseTransactionId': bill.expenseTransactionId,
      };
    }).toList();

    _liveBills.value = updatedBills;

    try {
      Provider.of<TransactionProvider>(
        context,
        listen: false,
      ).syncBillNotifications(provider.bills);
    } catch (_) {
      // Safe fallback when TransactionProvider is not in widget tree.
    }
  }

  // ==========================================
  // DISPOSE
  // ==========================================

  @override
  void dispose() {
    _billProvider?.removeListener(
      _scheduleBillSync,
    );

    _transactionsSegment.dispose();

    _liveBills.dispose();

    super.dispose();
  }

  // ==========================================
  // OPEN DRAWER
  // ==========================================

  void _openMenuDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  // ==========================================
  // PAGE NAVIGATION
  // ==========================================

  void _selectTab(int index) {
    if (!mounted) {
      return;
    }

    if (index < 0 || index >= pages.length) {
      return;
    }

    if (selectedIndex == index) {
      return;
    }

    setState(() {
      selectedIndex = index;
    });
  }

  // ==========================================
  // OPEN INCOME / EXPENSE
  // ==========================================

  void _openTransactionsSegment(int segment) {
    _transactionsSegment.value = segment;

    _selectTab(
      SmartSpendDrawer.indexTransactions,
    );
  }

  // ==========================================
  // OPEN FINANCIAL REPORT SCREEN
  // ==========================================

  void _openReportsScreen() {
    if (!mounted) {
      return;
    }

    Navigator.of(context).pushNamed('/reports');
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> logout() async {
    if (isLoggingOut) {
      return;
    }

    setState(() {
      isLoggingOut = true;
    });

    try {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      }
    } catch (e) {
      debugPrint('Logout error: $e');

      if (!mounted) {
        return;
      }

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

  // ==========================================
  // MAIN UI
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    final bottomIndex = selectedIndex < 4 ? selectedIndex : -1;

    final currentTitle = _pageTitles[selectedIndex];

    return PopScope(
      canPop: selectedIndex == SmartSpendDrawer.indexHome,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }

        if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
          Navigator.of(context).pop();
          return;
        }

        if (selectedIndex != SmartSpendDrawer.indexHome) {
          _selectTab(
            SmartSpendDrawer.indexHome,
          );
        }
      },
      child: Scaffold(
        key: _scaffoldKey,

        backgroundColor: bgColor,

        // ====================================
        // APP BAR
        // ====================================

        appBar: SmartSpendAppBar(
          title: currentTitle,

          onOpenMenu: _openMenuDrawer,

          onOpenProfile: () {
            _selectTab(
              SmartSpendDrawer.indexProfile,
            );
          },

          // Report export button
          extraActions: selectedIndex == SmartSpendDrawer.indexReports
              ? [
                  IconButton(
                    tooltip: 'Export Monthly Report (PDF / CSV)',
                    onPressed: _openReportsScreen,
                    icon: const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                ]
              : null,
        ),

        // ====================================
        // SIDE DRAWER
        // ====================================

        drawer: SmartSpendDrawer(
          selectedIndex: selectedIndex,
          onSelectPage: _selectTab,
          onLogoutRequested: logout,
          isLoggingOut: isLoggingOut,
        ),

        // ====================================
        // PAGE CONTENT
        // ====================================

        body: IndexedStack(
          index: selectedIndex,
          children: pages,
        ),

        // ====================================
        // BOTTOM NAVIGATION
        // ====================================

        bottomNavigationBar: CustomBottomNav(
          selectedIndex: bottomIndex,
          onItemSelected: _selectTab,
        ),
      ),
    );
  }
}

// ==============================================
// PLACEHOLDER TAB
// ==============================================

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
      backgroundColor: theme.scaffoldBackgroundColor,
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
                  color: theme.colorScheme.onSurfaceVariant,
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
