import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ==========================================
// BANK ACCOUNT TYPES
// ==========================================

class BankAccountTypes {
  static const List<String> all = [
    'Savings',
    'Current',
    'Credit Card',
    'Digital Wallet',
    'Cash',
  ];

  static bool isValid(String type) {
    return all.any(
      (item) => item.toLowerCase() == type.trim().toLowerCase(),
    );
  }

  static IconData iconFor(String type) {
    switch (type.trim().toLowerCase()) {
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

// ==========================================
// BANK ACCOUNT MODEL
// ==========================================

class BankAccount {
  final String id;

  final String bankName;

  final String accountName;

  final String accountType;

  final double initialBalance;

  final DateTime createdAt;

  final DateTime? updatedAt;

  final bool isActive;

  final String notes;

  const BankAccount({
    required this.id,
    required this.bankName,
    required this.accountName,
    required this.accountType,
    this.initialBalance = 0.0,
    required this.createdAt,
    this.updatedAt,
    this.isActive = true,
    this.notes = '',
  });

  // ==========================================
  // DISPLAY LABEL
  // ==========================================

  String get displayLabel {
    final bank = bankName.trim();
    final acc = accountName.trim();

    if (acc.isEmpty || acc.toLowerCase() == bank.toLowerCase()) {
      return bank;
    }

    return '$bank • $acc';
  }

  // ==========================================
  // ACCOUNT TYPE GETTERS
  // ==========================================

  bool get isSavings => accountType.toLowerCase() == 'savings';

  bool get isCurrent => accountType.toLowerCase() == 'current';

  bool get isCreditCard => accountType.toLowerCase() == 'credit card';

  bool get isDigitalWallet => accountType.toLowerCase() == 'digital wallet';

  bool get isCash => accountType.toLowerCase() == 'cash';

  IconData get icon => BankAccountTypes.iconFor(accountType);

  String get status => isActive ? 'Active' : 'Inactive';

  // ==========================================
  // VALIDATION
  // ==========================================

  bool get isValid {
    return id.trim().isNotEmpty &&
        !id.contains('/') &&
        bankName.trim().isNotEmpty &&
        BankAccountTypes.isValid(accountType) &&
        initialBalance.isFinite;
  }

  // ==========================================
  // SAFE AMOUNT PARSER
  // ==========================================

  static double _parseAmount(dynamic value) {
    if (value is num) {
      final amount = value.toDouble();

      return amount.isFinite ? amount : 0.0;
    }

    if (value is String) {
      final amount = double.tryParse(
        value.trim().replaceAll(',', ''),
      );

      if (amount != null && amount.isFinite) {
        return amount;
      }
    }

    return 0.0;
  }

  // ==========================================
  // SAFE DATE PARSER
  // ==========================================

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  // ==========================================
  // COPY WITH
  // ==========================================

  BankAccount copyWith({
    String? id,
    String? bankName,
    String? accountName,
    String? accountType,
    double? initialBalance,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    String? notes,
  }) {
    return BankAccount(
      id: id ?? this.id,
      bankName: bankName ?? this.bankName,
      accountName: accountName ?? this.accountName,
      accountType: accountType ?? this.accountType,
      initialBalance: initialBalance ?? this.initialBalance,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
    );
  }

  // ==========================================
  // SHAREDPREFERENCES JSON
  // ==========================================

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bankName': bankName,
      'accountName': accountName,
      'accountType': accountType,
      'initialBalance': initialBalance,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isActive': isActive,
      'notes': notes,
    };
  }

  // ==========================================
  // FROM JSON
  // ==========================================

  factory BankAccount.fromJson(
    Map<String, dynamic> json,
  ) {
    return BankAccount(
      id: json['id']?.toString() ?? '',
      bankName: json['bankName']?.toString() ?? '',
      accountName: json['accountName']?.toString() ?? '',
      accountType: json['accountType']?.toString() ?? 'Savings',
      initialBalance: _parseAmount(json['initialBalance']),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(json['updatedAt']),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      notes: json['notes']?.toString() ?? '',
    );
  }

  // ==========================================
  // FIREBASE MAP
  // ==========================================

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bankName': bankName.trim(),
      'accountName': accountName.trim(),
      'accountType': accountType.trim(),
      'initialBalance': initialBalance,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
      'isActive': isActive,
      'notes': notes.trim(),
    };
  }

  // ==========================================
  // FROM FIREBASE MAP
  // ==========================================

  factory BankAccount.fromMap(
    Map<String, dynamic> map,
  ) {
    return BankAccount.fromJson(map);
  }

  // ==========================================
  // FROM FIRESTORE DOCUMENT
  // ==========================================

  factory BankAccount.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return BankAccount.fromMap({
      ...?doc.data(),
      'id': doc.id,
    });
  }
}
