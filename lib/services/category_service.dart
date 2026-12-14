import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/category_model.dart';

class CategoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==========================================
  // CURRENT USER
  // ==========================================

  String get userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not logged in.');
    }

    return user.uid;
  }

  // ==========================================
  // FIREBASE COLLECTION
  // ==========================================

  CollectionReference<Map<String, dynamic>> get _categoriesCollection {
    return _firestore.collection('users').doc(userId).collection('categories');
  }

  // ==========================================
  // VALIDATION
  // ==========================================

  void _validateId(String id) {
    if (id.trim().isEmpty || id.contains('/')) {
      throw ArgumentError('Invalid category ID.');
    }

    final isPredefined = TransactionCategory.predefinedCategories.any(
      (category) => category.id == id,
    );

    if (isPredefined) {
      throw StateError(
        'Predefined categories cannot be modified.',
      );
    }
  }

  void _validateCategory(
    TransactionCategory category,
  ) {
    _validateId(category.id);

    if (!category.isCustom || !category.isValid) {
      throw ArgumentError(
        'Invalid custom category.',
      );
    }
  }

  // ==========================================
  // GENERATE CATEGORY ID
  // ==========================================

  String generateCategoryId() {
    return 'custom_${_categoriesCollection.doc().id}';
  }

  // ==========================================
  // DUPLICATE CATEGORY CHECK
  // ==========================================

  Future<bool> categoryExists({
    required String name,
    required TransactionType type,
    String? excludeId,
  }) async {
    final normalized = name.trim().toLowerCase();

    final predefinedExists = TransactionCategory.predefinedCategories.any(
      (category) =>
          category.id != excludeId &&
          category.type == type &&
          category.normalizedName == normalized,
    );

    if (predefinedExists) {
      return true;
    }

    final categories = await fetchCategories();

    return categories.any(
      (category) =>
          category.id != excludeId &&
          category.type == type &&
          category.normalizedName == normalized,
    );
  }

  // ==========================================
  // ADD CUSTOM CATEGORY
  // ==========================================

  Future<void> addCategory(
    TransactionCategory category,
  ) async {
    _validateCategory(category);

    final uid = userId;
    final collection = _categoriesCollection;

    final duplicate = await categoryExists(
      name: category.name,
      type: category.type,
    );

    if (_auth.currentUser?.uid != uid) {
      throw StateError('User session changed.');
    }

    if (duplicate) {
      throw StateError(
        'A category with this name already exists.',
      );
    }

    final reference = collection.doc(category.id);

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (snapshot.exists) {
          throw StateError(
            'Category already exists.',
          );
        }

        transaction.set(reference, {
          ...category.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }

  // ==========================================
  // SORT AND PARSE CATEGORIES
  // ==========================================

  List<TransactionCategory> _parseCategories(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final categories = snapshot.docs
        .map(TransactionCategory.fromFirestore)
        .where(
          (category) => category.isCustom && category.isValid,
        )
        .toList();

    categories.sort(
      (a, b) => a.normalizedName.compareTo(
        b.normalizedName,
      ),
    );

    return categories;
  }

  // ==========================================
  // REAL-TIME CATEGORY STREAM
  // ==========================================

  Stream<List<TransactionCategory>> getCategories() {
    return _categoriesCollection.snapshots().map(_parseCategories);
  }

  // ==========================================
  // FETCH CATEGORIES ONCE
  // ==========================================

  Future<List<TransactionCategory>> fetchCategories() async {
    final snapshot = await _categoriesCollection.get();

    return _parseCategories(snapshot);
  }

  // ==========================================
  // GET CATEGORY BY ID
  // ==========================================

  Future<TransactionCategory?> getCategoryById(
    String categoryId,
  ) async {
    _validateId(categoryId);

    final snapshot = await _categoriesCollection.doc(categoryId).get();

    if (!snapshot.exists) {
      return null;
    }

    return TransactionCategory.fromFirestore(
      snapshot,
    );
  }

  // ==========================================
  // UPDATE CUSTOM CATEGORY
  // ==========================================

  Future<void> updateCategory(
    TransactionCategory category,
  ) async {
    _validateCategory(category);

    final uid = userId;
    final reference = _categoriesCollection.doc(category.id);

    final duplicate = await categoryExists(
      name: category.name,
      type: category.type,
      excludeId: category.id,
    );

    if (_auth.currentUser?.uid != uid) {
      throw StateError('User session changed.');
    }

    if (duplicate) {
      throw StateError(
        'A category with this name already exists.',
      );
    }

    await _firestore.runTransaction<void>(
      (transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          throw StateError('Category not found.');
        }

        final existing = TransactionCategory.fromFirestore(
          snapshot,
        );

        // Preserve existing transaction types.
        if (existing.type != category.type) {
          throw StateError(
            'Existing category type cannot be changed.',
          );
        }

        transaction.update(reference, {
          'name': category.name.trim(),
          'normalizedName': category.normalizedName,
          'iconIndex': category.iconIndex,
          'colorValue': category.color.toARGB32(),
          'isActive': category.isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      },
    );
  }

  // ==========================================
  // DEACTIVATE CATEGORY
  // ==========================================

  Future<void> deactivateCategory(
    String categoryId,
  ) async {
    _validateId(categoryId);

    await _categoriesCollection.doc(categoryId).update({
      'isActive': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // REACTIVATE CATEGORY
  // ==========================================

  Future<void> activateCategory(
    String categoryId,
  ) async {
    _validateId(categoryId);

    await _categoriesCollection.doc(categoryId).update({
      'isActive': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // DELETE CATEGORY
  // ==========================================

  Future<void> deleteCategory(
    String categoryId,
  ) async {
    // Soft delete to preserve historical
    // transaction and report references.

    await deactivateCategory(categoryId);
  }

  // ==========================================
  // ACTIVE CATEGORIES
  // ==========================================

  Stream<List<TransactionCategory>> getActiveCategories() {
    return getCategories().map(
      (categories) =>
          categories.where((category) => category.isActive).toList(),
    );
  }

  // ==========================================
  // INACTIVE CATEGORIES
  // ==========================================

  Stream<List<TransactionCategory>> getInactiveCategories() {
    return getCategories().map(
      (categories) =>
          categories.where((category) => !category.isActive).toList(),
    );
  }

  // ==========================================
  // INCOME CATEGORIES
  // ==========================================

  Stream<List<TransactionCategory>> getIncomeCategories() {
    return getCategories().map(
      (categories) => categories
          .where(
            (category) => category.isIncome && category.isActive,
          )
          .toList(),
    );
  }

  // ==========================================
  // EXPENSE CATEGORIES
  // ==========================================

  Stream<List<TransactionCategory>> getExpenseCategories() {
    return getCategories().map(
      (categories) => categories
          .where(
            (category) => category.isExpense && category.isActive,
          )
          .toList(),
    );
  }

  // ==========================================
  // MIGRATE LOCAL CATEGORIES TO FIREBASE
  // ==========================================

  Future<void> migrateLocalCategories(
    List<TransactionCategory> localCategories,
  ) async {
    final migrationUserId = userId;
    final collection = _categoriesCollection;

    final customCategories =
        localCategories.where((category) => category.isCustom).toList();

    // Validate before starting migration.
    for (final category in customCategories) {
      _validateCategory(category);
    }

    for (final category in customCategories) {
      if (_auth.currentUser?.uid != migrationUserId) {
        throw StateError(
          'User changed during migration.',
        );
      }

      final reference = collection.doc(category.id);

      await _firestore.runTransaction<void>(
        (transaction) async {
          final snapshot = await transaction.get(reference);

          // Preserve existing cloud data.
          if (snapshot.exists) {
            return;
          }

          transaction.set(reference, {
            ...category.toMap(),
            'createdAt': category.createdAt == null
                ? FieldValue.serverTimestamp()
                : Timestamp.fromDate(
                    category.createdAt!,
                  ),
            'updatedAt': FieldValue.serverTimestamp(),
            'migratedAt': FieldValue.serverTimestamp(),
          });
        },
      );
    }
  }
}
