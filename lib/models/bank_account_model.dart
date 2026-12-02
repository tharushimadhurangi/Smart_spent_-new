import 'package:flutter/material.dart';

/// Supported account types when a user registers a bank account.
class BankAccountTypes {
  static const List<String> all = [
    'Savings',
    'Current',
    'Credit Card',
    'Digital Wallet',
    'Cash',
  ];

  static IconData iconFor(String type) {
    switch (type.toLowerCase()) {
      case 'credit card':
        return Icons.credit_card_rounded;
      case 'digital wallet':
        return Icons.phone_android_rounded;
      case 'cash':
        return Icons.account_balance_wallet_rounded;
      case 'current':
        return Icons.business_center_rounded;
      case 'savings':
      default:
        return Icons.account_balance_rounded;
    }
  }
}

/// Structured bank account entity managed from Menu > Bank Accounts
/// and selectable across Income and Expense forms.
class BankAccount {
  final String id;
  final String bankName;
  final String accountName;
  final String accountType;
  final double initialBalance;
  final DateTime createdAt;

  const BankAccount({
    required this.id,
    required this.bankName,
    required this.accountName,
    required this.accountType,
    this.initialBalance = 0.0,
    required this.createdAt,
  });

  /// Canonical label stored on transactions and shown in Select Bank Account.
  String get displayLabel {
    final bank = bankName.trim();
    final acc = accountName.trim();
    if (acc.isEmpty || acc.toLowerCase() == bank.toLowerCase()) {
      return bank;
    }
    return '$bank • $acc';
  }

  BankAccount copyWith({
    String? id,
    String? bankName,
    String? accountName,
    String? accountType,
    double? initialBalance,
    DateTime? createdAt,
  }) {
    return BankAccount(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      accountName: accountName ?? this.accountName,
      accountType: accountType ?? this.accountType,
      initialBalance: initialBalance ?? this.initialBalance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bankName': bankName,
      'accountName': accountName,
      'accountType': accountType,
      'initialBalance': initialBalance,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory BankAccount.fromJson(Map<String, dynamic> json) {
    return BankAccount(
      id: json['id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      bankName: json['bankName']?.toString() ?? '',
      accountName: json['accountName']?.toString() ?? '',
      accountType: json['accountType']?.toString() ?? 'Savings',
      initialBalance: (json['initialBalance'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
