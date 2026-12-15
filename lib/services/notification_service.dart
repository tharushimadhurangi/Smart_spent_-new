import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bill_model.dart';
import '../models/notification_model.dart';
import '../models/transaction_model.dart';

/// Local persistence and factory helpers for SmartSpend notifications.
class NotificationService {
  static const String _notificationsKeyPrefix =
      'smartspent_notifications_v1_user_';
  static const String _dedupeKeysPrefix =
      'smartspent_notification_dedupe_v1_user_';

  static String _scopedSuffix(String? userId) {
    return (userId != null && userId.trim().isNotEmpty)
        ? userId.trim()
        : 'guest';
  }

  static String _notificationsKey(String? userId) =>
      '$_notificationsKeyPrefix${_scopedSuffix(userId)}';

  static String _dedupeKeyStorageKey(String? userId) =>
      '$_dedupeKeysPrefix${_scopedSuffix(userId)}';

  static String dateKey(DateTime date) {
    final local = date.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  static String _uniqueId(String prefix) {
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}';
  }

  static Future<List<AppNotification>> loadNotifications({
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_notificationsKey(userId));

    if (jsonStr == null || jsonStr.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(jsonStr) as List<dynamic>;
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(AppNotification.fromJson)
          .where((n) => n.id.trim().isNotEmpty && n.title.trim().isNotEmpty)
          .toList();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveNotifications(
    List<AppNotification> notifications, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      notifications.map((item) => item.toJson()).toList(),
    );
    await prefs.setString(_notificationsKey(userId), encoded);
  }

  static Future<Set<String>> loadSeenDedupeKeys({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_dedupeKeyStorageKey(userId));
    if (list == null) return <String>{};
    return list.where((k) => k.trim().isNotEmpty).toSet();
  }

  static Future<void> saveSeenDedupeKeys(
    Set<String> keys, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_dedupeKeyStorageKey(userId), keys.toList());
  }

  static AppNotification createIncomeNotification(TransactionItem item) {
    final amountText = TransactionItem.formatCurrency(item.amount);
    final account = item.paymentMethod.trim();
    final description = account.isNotEmpty
        ? '${item.title} ($amountText) added to $account.'
        : '${item.title} ($amountText) was added to your balance.';

    return AppNotification(
      id: _uniqueId('income_${item.id}'),
      type: AppNotificationType.incomeAdded,
      title: 'Income Added Successfully',
      description: description,
      createdAt: DateTime.now(),
      dedupeKey: 'tx_income_${item.id}',
    );
  }

  static AppNotification createExpenseNotification(TransactionItem item) {
    final amountText = TransactionItem.formatCurrency(item.amount);
    final account = item.paymentMethod.trim();
    final description = account.isNotEmpty
        ? '${item.title} ($amountText) paid via $account.'
        : '${item.title} ($amountText) was recorded.';

    return AppNotification(
      id: _uniqueId('expense_${item.id}'),
      type: AppNotificationType.expenseRecorded,
      title: 'Expense Recorded Successfully',
      description: description,
      createdAt: DateTime.now(),
      dedupeKey: 'tx_expense_${item.id}',
    );
  }

  static AppNotification createBillReminderNotification(
    BillModel bill, {
    required DateTime reminderDate,
  }) {
    final amountText = TransactionItem.formatCurrency(bill.amount);
    final dueText = DateFormat('MMM d, yyyy').format(bill.dueDate.toLocal());
    final rKey = dateKey(reminderDate);

    return AppNotification(
      id: 'bill_reminder_${bill.id}_$rKey',
      type: AppNotificationType.upcomingBillReminder,
      title: 'Upcoming Bill Reminder',
      description: '${bill.name} ($amountText) is due on $dueText.',
      createdAt: DateTime.now(),
      dedupeKey: 'bill_reminder_${bill.id}_$rKey',
    );
  }

  static AppNotification createBillOverdueNotification(BillModel bill) {
    final amountText = TransactionItem.formatCurrency(bill.amount);
    final dueText = DateFormat('MMM d, yyyy').format(bill.dueDate.toLocal());
    final dKey = dateKey(bill.dueDate);

    return AppNotification(
      id: 'bill_overdue_${bill.id}_$dKey',
      type: AppNotificationType.billOverdue,
      title: 'Bill Overdue',
      description: '${bill.name} ($amountText) was due on $dueText.',
      createdAt: DateTime.now(),
      dedupeKey: 'bill_overdue_${bill.id}_$dKey',
    );
  }

  static AppNotification createBillPaidNotification({
    required String billName,
    required double amount,
    required String paymentMethod,
    DateTime? paidDate,
  }) {
    final amountText = TransactionItem.formatCurrency(amount);
    final method = paymentMethod.trim();
    final description = method.isNotEmpty
        ? '$billName ($amountText) paid via $method.'
        : '$billName ($amountText) has been marked as paid.';

    return AppNotification(
      id: _uniqueId('bill_paid'),
      type: AppNotificationType.billPaymentCompleted,
      title: 'Bill Payment Completed',
      description: description,
      createdAt: paidDate ?? DateTime.now(),
    );
  }

  static AppNotification createWarrantyExpiringNotification({
    required String id,
    required String productName,
    required DateTime expiryDate,
  }) {
    final expiryText = DateFormat('MMM d, yyyy').format(expiryDate.toLocal());
    final eKey = dateKey(expiryDate);

    return AppNotification(
      id: 'warranty_expiring_${id}_$eKey',
      type: AppNotificationType.warrantyExpiringSoon,
      title: 'Warranty Expiring Soon',
      description: '$productName warranty expires on $expiryText.',
      createdAt: DateTime.now(),
      dedupeKey: 'warranty_expiring_${id}_$eKey',
    );
  }

  static AppNotification createWarrantyExpiredNotification({
    required String id,
    required String productName,
    required DateTime expiryDate,
  }) {
    final expiryText = DateFormat('MMM d, yyyy').format(expiryDate.toLocal());
    final eKey = dateKey(expiryDate);

    return AppNotification(
      id: 'warranty_expired_${id}_$eKey',
      type: AppNotificationType.warrantyExpired,
      title: 'Warranty Expired',
      description: '$productName warranty expired on $expiryText.',
      createdAt: DateTime.now(),
      dedupeKey: 'warranty_expired_${id}_$eKey',
    );
  }
}
