import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';

/// Supported notification categories across SmartSpend.
enum AppNotificationType {
  incomeAdded,
  expenseRecorded,
  upcomingBillReminder,
  billPaymentCompleted,
  billOverdue,
  warrantyExpiringSoon,
  warrantyExpired,
}

extension AppNotificationTypeX on AppNotificationType {
  String get storageKey {
    switch (this) {
      case AppNotificationType.incomeAdded:
        return 'incomeAdded';
      case AppNotificationType.expenseRecorded:
        return 'expenseRecorded';
      case AppNotificationType.upcomingBillReminder:
        return 'upcomingBillReminder';
      case AppNotificationType.billPaymentCompleted:
        return 'billPaymentCompleted';
      case AppNotificationType.billOverdue:
        return 'billOverdue';
      case AppNotificationType.warrantyExpiringSoon:
        return 'warrantyExpiringSoon';
      case AppNotificationType.warrantyExpired:
        return 'warrantyExpired';
    }
  }

  static AppNotificationType fromStorageKey(String? raw) {
    for (final value in AppNotificationType.values) {
      if (value.storageKey == raw) {
        return value;
      }
    }
    return AppNotificationType.incomeAdded;
  }

  IconData get icon {
    switch (this) {
      case AppNotificationType.incomeAdded:
        return Icons.south_west_rounded;
      case AppNotificationType.expenseRecorded:
        return Icons.north_east_rounded;
      case AppNotificationType.upcomingBillReminder:
        return Icons.notifications_active_outlined;
      case AppNotificationType.billPaymentCompleted:
        return Icons.check_circle_outline_rounded;
      case AppNotificationType.billOverdue:
        return Icons.warning_amber_rounded;
      case AppNotificationType.warrantyExpiringSoon:
        return Icons.verified_user_outlined;
      case AppNotificationType.warrantyExpired:
        return Icons.event_busy_rounded;
    }
  }

  Color get accentColor {
    switch (this) {
      case AppNotificationType.incomeAdded:
        return AppColors.primary;
      case AppNotificationType.expenseRecorded:
        return AppColors.error;
      case AppNotificationType.upcomingBillReminder:
        return AppColors.warning;
      case AppNotificationType.billPaymentCompleted:
        return AppColors.secondary;
      case AppNotificationType.billOverdue:
        return AppColors.error;
      case AppNotificationType.warrantyExpiringSoon:
        return const Color(0xFFD97706);
      case AppNotificationType.warrantyExpired:
        return const Color(0xFFB91C1C);
    }
  }

  Color subtleBackground({required bool isDark}) {
    if (isDark) {
      return accentColor.withValues(alpha: 0.18);
    }
    switch (this) {
      case AppNotificationType.incomeAdded:
        return const Color(0xFFE6F4EC);
      case AppNotificationType.expenseRecorded:
        return const Color(0xFFFDECEC);
      case AppNotificationType.upcomingBillReminder:
        return const Color(0xFFFEF5E7);
      case AppNotificationType.billPaymentCompleted:
        return const Color(0xFFE8F5EE);
      case AppNotificationType.billOverdue:
        return const Color(0xFFFDECEC);
      case AppNotificationType.warrantyExpiringSoon:
        return const Color(0xFFFEF3C7);
      case AppNotificationType.warrantyExpired:
        return const Color(0xFFFEE2E2);
    }
  }
}

/// Persisted in-app notification item.
class AppNotification {
  final String id;
  final AppNotificationType type;
  final String title;
  final String description;
  final DateTime createdAt;
  final bool isRead;
  final String? dedupeKey;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.createdAt,
    this.isRead = false,
    this.dedupeKey,
  });

  AppNotification copyWith({
    String? id,
    AppNotificationType? type,
    String? title,
    String? description,
    DateTime? createdAt,
    bool? isRead,
    String? dedupeKey,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      dedupeKey: dedupeKey ?? this.dedupeKey,
    );
  }

  String get formattedTimestamp {
    final now = DateTime.now();
    final local = createdAt.toLocal();
    final timeStr = DateFormat('h:mm a').format(local);
    final today = DateTime(now.year, now.month, now.day);
    final itemDate = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(itemDate).inDays;

    if (diffDays == 0) {
      return 'Today • $timeStr';
    }
    if (diffDays == 1) {
      return 'Yesterday • $timeStr';
    }
    return '${DateFormat('MMM d, yyyy').format(local)} • $timeStr';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.storageKey,
      'title': title,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'isRead': isRead,
      'dedupeKey': dedupeKey,
    };
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.tryParse(
          (json['createdAt'] ?? '').toString(),
        ) ??
        DateTime.now();

    return AppNotification(
      id: (json['id'] ?? '').toString(),
      type: AppNotificationTypeX.fromStorageKey(json['type']?.toString()),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      createdAt: parsedDate,
      isRead: json['isRead'] == true,
      dedupeKey: json['dedupeKey']?.toString(),
    );
  }
}
