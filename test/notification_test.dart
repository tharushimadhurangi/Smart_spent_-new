import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smart_spent_new/models/bill_model.dart';
import 'package:smart_spent_new/models/category_model.dart';
import 'package:smart_spent_new/models/notification_model.dart';
import 'package:smart_spent_new/models/transaction_model.dart';
import 'package:smart_spent_new/providers/transaction_provider.dart';
import 'package:smart_spent_new/screens/notifications_screen.dart';
import 'package:smart_spent_new/theme/app_theme.dart';
import 'package:smart_spent_new/wideget/smart_spend_app_bar.dart';

Widget _buildNotificationTestApp({
  required TransactionProvider provider,
  required Widget home,
}) {
  return ChangeNotifierProvider<TransactionProvider>.value(
    value: provider,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: home,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Notification Provider & Persistence Tests', () {
    test('Adding income and expense automatically creates unread notifications',
        () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(provider.notifications, isEmpty);
      expect(provider.unreadNotificationCount, equals(0));

      await provider.addTransaction(
        TransactionItem(
          id: 'inc_1',
          title: 'Monthly Salary',
          amount: 75000,
          type: TransactionType.income,
          categoryId: 'salary',
          date: DateTime.now(),
          paymentMethod: 'HNB • Savings',
        ),
      );

      expect(provider.notifications.length, equals(1));
      expect(provider.unreadNotificationCount, equals(1));
      expect(
        provider.notifications.first.type,
        equals(AppNotificationType.incomeAdded),
      );
      expect(
        provider.notifications.first.title,
        equals('Income Added Successfully'),
      );

      await provider.addTransaction(
        TransactionItem(
          id: 'exp_1',
          title: 'Grocery Shopping',
          amount: 4200,
          type: TransactionType.expense,
          categoryId: 'food',
          date: DateTime.now(),
          paymentMethod: 'Cash',
        ),
      );

      expect(provider.notifications.length, equals(2));
      expect(provider.unreadNotificationCount, equals(2));
      expect(
        provider.notifications.first.type,
        equals(AppNotificationType.expenseRecorded),
      );
      expect(
        provider.notifications.first.title,
        equals('Expense Recorded Successfully'),
      );
    });

    test(
        'Bill reminders avoid duplicates for same bill and reminder date, and bill payment creates notification',
        () async {
      final provider = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      final now = DateTime.now();
      final dueInTwoDays = DateTime(now.year, now.month, now.day + 2);
      final overdueDate = DateTime(now.year, now.month, now.day - 2);

      final bills = [
        BillModel(
          id: 'bill_1',
          name: 'Internet Fiber',
          category: 'Internet',
          amount: 4500,
          dueDate: dueInTwoDays,
          reminder: '3 days before',
        ),
        BillModel(
          id: 'bill_2',
          name: 'Water Bill',
          category: 'Water',
          amount: 1800,
          dueDate: overdueDate,
          reminder: '3 days before',
        ),
      ];

      await provider.syncBillNotifications(bills);
      expect(provider.notifications.length, equals(2));
      expect(
        provider.notifications.any(
          (n) =>
              n.type == AppNotificationType.upcomingBillReminder &&
              n.title == 'Upcoming Bill Reminder' &&
              n.description.contains('Internet Fiber'),
        ),
        isTrue,
      );
      expect(
        provider.notifications.any(
          (n) =>
              n.type == AppNotificationType.billOverdue &&
              n.title == 'Bill Overdue' &&
              n.description.contains('Water Bill'),
        ),
        isTrue,
      );

      // Syncing the exact same bills again must not duplicate reminders
      await provider.syncBillNotifications(bills);
      expect(provider.notifications.length, equals(2));

      // Marking bill as paid creates Bill Payment Completed notification
      await provider.addBillPaidNotification(
        billName: 'Internet Fiber',
        amount: 4500,
        paymentMethod: 'BOC Savings',
      );
      expect(provider.notifications.length, equals(3));
      expect(
        provider.notifications.first.type,
        equals(AppNotificationType.billPaymentCompleted),
      );
      expect(
        provider.notifications.first.title,
        equals('Bill Payment Completed'),
      );
    });

    test('Notifications persist across provider restart with read/unread state',
        () async {
      final provider1 = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      await provider1.addTransaction(
        TransactionItem(
          id: 'inc_persist',
          title: 'Freelance Payout',
          amount: 20000,
          type: TransactionType.income,
          categoryId: 'freelance',
          date: DateTime.now(),
        ),
      );
      await provider1.addTransaction(
        TransactionItem(
          id: 'exp_persist',
          title: 'Electricity',
          amount: 3000,
          type: TransactionType.expense,
          categoryId: 'bills',
          date: DateTime.now(),
        ),
      );

      final firstId = provider1.notifications.first.id;
      await provider1.markNotificationAsRead(firstId);
      expect(provider1.unreadNotificationCount, equals(1));

      // Simulate app restart with a fresh TransactionProvider instance
      final provider2 = TransactionProvider(listenToAuth: false);
      await Future.delayed(const Duration(milliseconds: 50));

      expect(provider2.notifications.length, equals(2));
      expect(provider2.unreadNotificationCount, equals(1));
      expect(
        provider2.notifications.firstWhere((n) => n.id == firstId).isRead,
        isTrue,
      );
    });
  });

  group('Notification Bell & Screen Widget Tests', () {
    testWidgets(
        'Bell icon shows unread badge, opens NotificationsScreen, supports filters, read toggle, Mark All as Read, and Clear All with confirmation',
        (WidgetTester tester) async {
      final provider = TransactionProvider(listenToAuth: false);
      await tester.pump(const Duration(milliseconds: 50));

      await tester.pumpWidget(
        _buildNotificationTestApp(
          provider: provider,
          home: const Scaffold(
            appBar: SmartSpendAppBar(
              title: 'Home',
              showProfileAction: false,
            ),
            body: Center(child: Text('Dashboard Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Add income & expense -> Bell unread badge should update to 2
      await provider.addTransaction(
        TransactionItem(
          id: 'w_inc_1',
          title: 'Salary',
          amount: 50000,
          type: TransactionType.income,
          categoryId: 'salary',
          date: DateTime.now(),
        ),
      );
      await provider.addTransaction(
        TransactionItem(
          id: 'w_exp_1',
          title: 'Coffee',
          amount: 650,
          type: TransactionType.expense,
          categoryId: 'food',
          date: DateTime.now(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Tap Bell icon -> opens NotificationsScreen
      await tester.tap(find.byTooltip('Notifications'));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('2 unread'), findsOneWidget);
      expect(find.text('Income Added Successfully'), findsOneWidget);
      expect(find.text('Expense Recorded Successfully'), findsOneWidget);

      // Tap first notification -> becomes Read and unread count decreases to 1
      await tester.tap(find.text('Expense Recorded Successfully'));
      await tester.pumpAndSettle();

      expect(provider.unreadNotificationCount, equals(1));
      expect(find.text('1 unread'), findsOneWidget);

      // Filter by Unread -> only unread notification visible
      await tester.tap(find.text('Unread'));
      await tester.pumpAndSettle();

      expect(find.text('Income Added Successfully'), findsOneWidget);
      expect(find.text('Expense Recorded Successfully'), findsNothing);

      // Switch back to All -> both visible
      await tester.tap(find.text('All'));
      await tester.pumpAndSettle();
      expect(find.text('Expense Recorded Successfully'), findsOneWidget);

      // Tap Mark All as Read -> unread count becomes 0
      await tester.tap(find.text('Mark All as Read'));
      await tester.pumpAndSettle();

      expect(provider.unreadNotificationCount, equals(0));
      expect(find.text('1 unread'), findsNothing);

      // Switch to Unread -> empty unread state
      await tester.tap(find.text('Unread'));
      await tester.pumpAndSettle();
      expect(find.text('No unread notifications'), findsOneWidget);

      // Tap Clear All -> confirmation dialog -> confirm removes all
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();

      expect(find.text('Clear All Notifications?'), findsOneWidget);
      await tester.tap(find.text('Clear All').last);
      await tester.pumpAndSettle();

      expect(provider.notifications, isEmpty);
      expect(find.text('No notifications yet'), findsOneWidget);

      // Navigate back to Home -> Bell badge is gone (0 unread)
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Dashboard Content'), findsOneWidget);
      expect(find.text('2'), findsNothing);
      expect(find.text('1'), findsNothing);
    });
  });
}
