import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType {
  income,
  expense,
}

class TransactionCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final TransactionType type;
  final bool isCustom;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const TransactionCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.type,
    this.isCustom = false,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  // ==========================================
  // CUSTOM ICON PALETTE
  // ==========================================

  static const List<IconData> customIconPalette = [
    Icons.label_rounded,
    Icons.savings_rounded,
    Icons.storefront_rounded,
    Icons.fastfood_rounded,
    Icons.directions_car_rounded,
    Icons.home_work_rounded,
    Icons.flight_rounded,
    Icons.sports_esports_rounded,
    Icons.pets_rounded,
    Icons.movie_rounded,
    Icons.fitness_center_rounded,
    Icons.coffee_rounded,
  ];

  // ==========================================
  // PREDEFINED CATEGORIES
  // ==========================================

  static const List<TransactionCategory> predefinedCategories = [
    TransactionCategory(
      id: 'food',
      name: 'Food & Dining',
      icon: Icons.restaurant_rounded,
      color: Color(0xFFF97316),
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'transport',
      name: 'Transport',
      icon: Icons.directions_bus_rounded,
      color: Color(0xFF3B82F6),
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'shopping',
      name: 'Shopping',
      icon: Icons.shopping_bag_rounded,
      color: Color(0xFFEC4899),
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'bills',
      name: 'Bills',
      icon: Icons.receipt_long_rounded,
      color: Color(0xFF10B981),
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'salary',
      name: 'Salary',
      icon: Icons.work_rounded,
      color: Color(0xFF06B6D4),
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'business',
      name: 'Business',
      icon: Icons.storefront_rounded,
      color: Color(0xFF16A34A),
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'others',
      name: 'Other',
      icon: Icons.more_horiz_rounded,
      color: Color(0xFFA855F7),
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'other_income',
      name: 'Other Income',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFF14B8A6),
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'gift',
      name: 'Gift',
      icon: Icons.card_giftcard_rounded,
      color: Color(0xFF10B981),
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'freelance',
      name: 'Freelance',
      icon: Icons.laptop_mac_rounded,
      color: Color(0xFF8B5CF6),
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'investments',
      name: 'Investment',
      icon: Icons.trending_up_rounded,
      color: Color(0xFF0284C7),
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'health',
      name: 'Health',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFEF4444),
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'entertainment',
      name: 'Entertainment',
      icon: Icons.movie_rounded,
      color: Color(0xFFF59E0B),
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'education',
      name: 'Education',
      icon: Icons.school_rounded,
      color: Color(0xFF6366F1),
      type: TransactionType.expense,
    ),
  ];

  // ==========================================
  // CUSTOM CATEGORY STORAGE
  // ==========================================

  static List<TransactionCategory> _customCategories = [];

  static void setCustomCategories(
    List<TransactionCategory> custom,
  ) {
    final unique = <String, TransactionCategory>{};

    for (final category in custom) {
      if (category.isCustom && category.isValid) {
        unique[category.id] = category;
      }
    }

    _customCategories = unique.values.toList();
  }

  static List<TransactionCategory> get customCategories =>
      List.unmodifiable(_customCategories);

  // ==========================================
  // CATEGORY GETTERS
  // ==========================================

  bool get isIncome => type == TransactionType.income;

  bool get isExpense => type == TransactionType.expense;

  bool get isPredefined => !isCustom;

  String get typeName => type.name;

  String get status => isActive ? 'Active' : 'Inactive';

  String get normalizedName => name.trim().toLowerCase();

  bool get isValid {
    return id.trim().isNotEmpty &&
        !id.contains('/') &&
        name.trim().isNotEmpty &&
        (!isCustom ||
            !predefinedCategories.any(
              (category) => category.id == id,
            ));
  }

  int get iconIndex {
    final index = customIconPalette.indexOf(icon);

    return index >= 0 ? index : 0;
  }

  // ==========================================
  // ACTIVE INCOME CATEGORIES
  // ==========================================

  static List<TransactionCategory> get incomeCategories => [
        ...predefinedCategories.where(
          (c) => c.isIncome,
        ),
        ..._customCategories.where(
          (c) => c.isIncome && c.isActive,
        ),
      ];

  // ==========================================
  // ACTIVE EXPENSE CATEGORIES
  // ==========================================

  static List<TransactionCategory> get expenseCategories => [
        ...predefinedCategories.where(
          (c) => c.isExpense,
        ),
        ..._customCategories.where(
          (c) => c.isExpense && c.isActive,
        ),
      ];

  // ==========================================
  // ALL CATEGORIES
  // ==========================================

  static List<TransactionCategory> get allCategories => [
        ...predefinedCategories,
        ..._customCategories,
      ];

  static List<TransactionCategory> get activeCustomCategories =>
      _customCategories.where((c) => c.isActive).toList();

  static List<TransactionCategory> get inactiveCustomCategories =>
      _customCategories.where((c) => !c.isActive).toList();

  // ==========================================
  // FIND CATEGORY BY ID
  // ==========================================

  static TransactionCategory getById(
    String id, [
    TransactionType? fallbackType,
  ]) {
    for (final category in allCategories) {
      if (category.id == id) {
        return category;
      }
    }

    final fallbackId =
        fallbackType == TransactionType.income ? 'other_income' : 'others';

    return predefinedCategories.firstWhere(
      (category) => category.id == fallbackId,
    );
  }

  // ==========================================
  // DUPLICATE CATEGORY CHECK
  // ==========================================

  static bool categoryExists({
    required String name,
    required TransactionType type,
    String? excludeId,
  }) {
    final normalized = name.trim().toLowerCase();

    return allCategories.any(
      (category) =>
          category.id != excludeId &&
          category.type == type &&
          category.normalizedName == normalized,
    );
  }

  // ==========================================
  // COPY WITH
  // ==========================================

  TransactionCategory copyWith({
    String? id,
    String? name,
    IconData? icon,
    Color? color,
    TransactionType? type,
    bool? isCustom,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      type: type ?? this.type,
      isCustom: isCustom ?? this.isCustom,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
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

  static int? _parseInt(dynamic value) {
    if (value is num && value.isFinite) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value);
    }

    return null;
  }

  // ==========================================
  // SHAREDPREFERENCES JSON
  // ==========================================

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'iconIndex': iconIndex,
      'colorValue': color.toARGB32(),
      'type': type.name,
      'isCustom': isCustom,
      'isActive': isActive,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  // ==========================================
  // FROM JSON
  // ==========================================

  factory TransactionCategory.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawIndex = _parseInt(json['iconIndex']) ?? 0;

    final safeIndex =
        rawIndex >= 0 && rawIndex < customIconPalette.length ? rawIndex : 0;

    final isIncome = json['type']?.toString().toLowerCase() == 'income';

    final defaultColor = isIncome ? 0xFF16834A : 0xFFD63737;

    final rawColor = _parseInt(json['colorValue']) ?? defaultColor;

    final colorValue =
        rawColor >= 0 && rawColor <= 0xFFFFFFFF ? rawColor : defaultColor;

    final id = json['id']?.toString() ?? '';

    final isCustom = json['isCustom'] is bool ? json['isCustom'] as bool : true;

    if (!isCustom) {
      for (final category in predefinedCategories) {
        if (category.id == id) {
          return category;
        }
      }
    }

    return TransactionCategory(
      id: id,
      name: json['name']?.toString() ?? '',
      icon: customIconPalette[safeIndex],
      color: Color(colorValue),
      type: isIncome ? TransactionType.income : TransactionType.expense,
      isCustom: isCustom,
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  // ==========================================
  // FIRESTORE MAP
  // ==========================================

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name.trim(),
      'normalizedName': normalizedName,
      'iconIndex': iconIndex,
      'colorValue': color.toARGB32(),
      'type': type.name,
      'isCustom': isCustom,
      'isActive': isActive,
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'updatedAt': updatedAt == null ? null : Timestamp.fromDate(updatedAt!),
    };
  }

  // ==========================================
  // FROM FIRESTORE MAP
  // ==========================================

  factory TransactionCategory.fromMap(
    Map<String, dynamic> map,
  ) {
    return TransactionCategory.fromJson(map);
  }

  // ==========================================
  // FROM FIRESTORE DOCUMENT
  // ==========================================

  factory TransactionCategory.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return TransactionCategory.fromMap({
      ...?doc.data(),
      'id': doc.id,
    });
  }
}
