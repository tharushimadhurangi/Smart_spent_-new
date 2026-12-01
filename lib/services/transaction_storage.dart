import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_model.dart';

class TransactionStorage {
  static const String _keyPrefix = 'smartspent_transactions_user_';
  static const String _bankAccountsKeyPrefix = 'smartspent_bank_accounts_user_';

  static const List<String> defaultBankAccounts = [
    'Sampath Bank',
    'Commercial Bank',
    'Bank of Ceylon',
    'HNB',
    "People's Bank",
    'Cash Wallet',
  ];

  static String _scopedSuffix(String? userId) {
    return (userId != null && userId.trim().isNotEmpty)
        ? userId.trim()
        : 'guest';
  }

  static String _storageKey(String? userId) =>
      '$_keyPrefix${_scopedSuffix(userId)}';

  static String _bankAccountsKey(String? userId) =>
      '$_bankAccountsKeyPrefix${_scopedSuffix(userId)}';

  static Future<List<TransactionItem>> loadTransactions({String? userId}) async {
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

  static Future<List<String>> loadBankAccounts({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_bankAccountsKey(userId));

    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(jsonStr) as List<dynamic>;
        final accounts = decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (accounts.isNotEmpty) {
          return accounts;
        }
      } catch (_) {
        // Fallback to defaults if stored value is invalid
      }
    }

    return List<String>.from(defaultBankAccounts);
  }

  static Future<void> saveBankAccounts(
    List<String> accounts, {
    String? userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_bankAccountsKey(userId), jsonEncode(accounts));
  }
}
