import 'package:flutter/material.dart';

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

  const TransactionCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.type,
    this.isCustom = false,
  });

  /// Tree-shake-safe constant icon palette for user-added categories.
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

  // Predefined Categories matching design
  static const List<TransactionCategory> predefinedCategories = [
    TransactionCategory(
      id: 'food',
      name: 'Food & Dining',
      icon: Icons.restaurant_rounded,
      color: Color(0xFFF97316), // Orange
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'transport',
      name: 'Transport',
      icon: Icons.directions_bus_rounded,
      color: Color(0xFF3B82F6), // Blue
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'shopping',
      name: 'Shopping',
      icon: Icons.shopping_bag_rounded,
      color: Color(0xFFEC4899), // Pink
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'bills',
      name: 'Bills',
      icon: Icons.receipt_long_rounded,
      color: Color(0xFF10B981), // Teal/Green
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'salary',
      name: 'Salary',
      icon: Icons.work_rounded,
      color: Color(0xFF06B6D4), // Cyan
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'business',
      name: 'Business',
      icon: Icons.storefront_rounded,
      color: Color(0xFF16A34A), // Emerald
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'others',
      name: 'Other',
      icon: Icons.more_horiz_rounded,
      color: Color(0xFFA855F7), // Purple
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'other_income',
      name: 'Other Income',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFF14B8A6), // Teal
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'gift',
      name: 'Gift',
      icon: Icons.card_giftcard_rounded,
      color: Color(0xFF10B981), // Green
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'freelance',
      name: 'Freelance',
      icon: Icons.laptop_mac_rounded,
      color: Color(0xFF8B5CF6), // Violet
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'investments',
      name: 'Investment',
      icon: Icons.trending_up_rounded,
      color: Color(0xFF0284C7), // Sky Blue
      type: TransactionType.income,
    ),
    TransactionCategory(
      id: 'health',
      name: 'Health',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFEF4444), // Red
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'entertainment',
      name: 'Entertainment',
      icon: Icons.movie_rounded,
      color: Color(0xFFF59E0B), // Amber
      type: TransactionType.expense,
    ),
    TransactionCategory(
      id: 'education',
      name: 'Education',
      icon: Icons.school_rounded,
      color: Color(0xFF6366F1), // Indigo
      type: TransactionType.expense,
    ),
  ];

  static List<TransactionCategory> _customCategories = [];

  static void setCustomCategories(List<TransactionCategory> custom) {
    _customCategories = List<TransactionCategory>.from(custom);
  }

  static List<TransactionCategory> get customCategories =>
      List.unmodifiable(_customCategories);

  static List<TransactionCategory> get incomeCategories => [
        ...predefinedCategories.where((c) => c.type == TransactionType.income),
        ..._customCategories.where((c) => c.type == TransactionType.income),
      ];

  static List<TransactionCategory> get expenseCategories => [
        ...predefinedCategories.where((c) => c.type == TransactionType.expense),
        ..._customCategories.where((c) => c.type == TransactionType.expense),
      ];

  static List<TransactionCategory> get allCategories => [
        ...predefinedCategories,
        ..._customCategories,
      ];

  static TransactionCategory getById(
    String id, [
    TransactionType? fallbackType,
  ]) {
    final found = allCategories.where((c) => c.id == id);
    if (found.isNotEmpty) return found.first;

    if (fallbackType == TransactionType.income) {
      return incomeCategories.first;
    }
    return expenseCategories.first;
  }

  Map<String, dynamic> toJson() {
    final iconIdx = customIconPalette.indexOf(icon);
    return {
      'id': id,
      'name': name,
      'iconIndex': iconIdx >= 0 ? iconIdx : 0,
      'colorValue': color.toARGB32(),
      'type': type == TransactionType.income ? 'income' : 'expense',
    };
  }

  factory TransactionCategory.fromJson(Map<String, dynamic> json) {
    final rawIdx = (json['iconIndex'] as num?)?.toInt() ?? 0;
    final safeIdx =
        (rawIdx >= 0 && rawIdx < customIconPalette.length) ? rawIdx : 0;
    final isInc = json['type'] == 'income';
    final colorVal = (json['colorValue'] as num?)?.toInt() ??
        (isInc ? 0xFF16834A : 0xFFD63737);

    return TransactionCategory(
      id: json['id']?.toString() ??
          'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: json['name']?.toString() ?? 'Custom',
      icon: customIconPalette[safeIdx],
      color: Color(colorVal),
      type: isInc ? TransactionType.income : TransactionType.expense,
      isCustom: true,
    );
  }
}
