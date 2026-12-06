import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/bank_account_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class TransactionStorage {
  static const String _keyPrefix = 'smartspent_transactions_user_';
  static const String _bankAccountsKeyPrefix =
      'smartspent_bank_accounts_v2_user_';
  static const String _categoriesKeyPrefix =
      'smartspent_custom_categories_user_';

  static String _scopedSuffix(String? userId) {
    return (userId != null && userId.trim().isNotEmpty)
        ? userId.trim()
        : 'guest';
  }

  static String _storageKey(String? userId) =>
      '$_keyPrefix${_scopedSuffix(userId)}';

  static String _bankAccountsKey(String? userId) =>
      '$_bankAccountsKeyPrefix${_scopedSuffix(userId)}';

  static String _categoriesKey(String? userId) =>
      '$_categoriesKeyPrefix${_scopedSuffix(userId)}';

  static Future<List<TransactionItem>> loadTransactions(
      {String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_storageKey(userId));

    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr) as List<dynamic>;
        return decoded
            .map((item) =>
                TransactionItem.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {
        return [];
      }
    }

    // Real users start cleanly with empty records (no dummy data)
    return [];
  }

  static Future<void> saveTransactions(
    List<TransactionItem> list, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = list.map((item) => item.toJson()).toList();
    await prefs.setString(_storageKey(userId), jsonEncode(jsonList));
  }

  static Future<List<BankAccount>> loadBankAccounts({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_bankAccountsKey(userId));

    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr) as List<dynamic>;
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(BankAccount.fromJson)
            .where((a) => a.bankName.trim().isNotEmpty)
            .toList();
      } catch (_) {
        return [];
      }
    }

    // Users add their own bank accounts from Menu > Bank Accounts
    return [];
  }

  static Future<void> saveBankAccounts(
    List<BankAccount> accounts, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = accounts.map((a) => a.toJson()).toList();
    await prefs.setString(_bankAccountsKey(userId), jsonEncode(jsonList));
  }

  static Future<List<TransactionCategory>> loadCustomCategories({
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_categoriesKey(userId));

    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr) as List<dynamic>;
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(TransactionCategory.fromJson)
            .where((c) => c.name.trim().isNotEmpty)
            .toList();
      } catch (_) {
        return [];
      }
    }
    return [];
  }

  static Future<void> saveCustomCategories(
    List<TransactionCategory> categories, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = categories.map((c) => c.toJson()).toList();
    await prefs.setString(_categoriesKey(userId), jsonEncode(jsonList));
  }
}
