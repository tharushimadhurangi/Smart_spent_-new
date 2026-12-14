import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:smart_spent_new/models/bill_model.dart';

class BillService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Current logged-in user
  String get userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('User is not logged in');
    }

    return user.uid;
  }

  // User document
  DocumentReference<Map<String, dynamic>> _userDoc(
    String uid,
  ) {
    return _firestore.collection('users').doc(uid);
  }

  // User-specific bills collection
  CollectionReference<Map<String, dynamic>> get _billsCollection {
    return _userDoc(userId).collection('bills');
  }

  // Generate new bill ID
  String generateBillId() {
    return _billsCollection.doc().id;
  }

  // Validate bill
  void _validateBill(BillModel bill) {
    if (bill.id.trim().isEmpty) {
      throw ArgumentError('Invalid bill ID');
    }

    if (bill.name.trim().isEmpty) {
      throw ArgumentError('Bill name is required');
    }

    if (!bill.amount.isFinite || bill.amount <= 0) {
      throw ArgumentError(
        'Bill amount must be greater than zero',
      );
    }

    if (bill.category.trim().isEmpty) {
      throw ArgumentError('Category is required');
    }
  }

  // Add new bill
  Future<void> addBill(BillModel bill) async {
    _validateBill(bill);

    if (bill.isPaid) {
      throw StateError(
        'Create the bill before recording payment',
      );
    }

    final ref = _billsCollection.doc(bill.id);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (snapshot.exists) {
        throw StateError('Bill already exists');
      }

      transaction.set(ref, {
        ...bill.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Get real-time bills
  Stream<List<BillModel>> getBills() {
    return _billsCollection.snapshots().map((snapshot) {
      final bills = snapshot.docs.map((doc) {
        return BillModel.fromFirestore(doc);
      }).toList();

      bills.sort(
        (a, b) => a.dueDate.compareTo(b.dueDate),
      );

      return bills;
    });
  }

  // Get bill by ID
  Future<BillModel?> getBillById(
    String billId,
  ) async {
    final snapshot = await _billsCollection.doc(billId).get();

    if (!snapshot.exists) {
      return null;
    }

    return BillModel.fromFirestore(snapshot);
  }

  // Update existing bill
  Future<void> updateBill(BillModel bill) async {
    _validateBill(bill);

    final ref = _billsCollection.doc(bill.id);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        throw StateError('Bill not found');
      }

      final existingBill = BillModel.fromFirestore(snapshot);

      if (existingBill.isPaid) {
        throw StateError(
          'Mark this bill as unpaid before editing',
        );
      }

      if (bill.isPaid) {
        throw StateError(
          'Use the bill payment operation',
        );
      }

      transaction.update(ref, {
        'name': bill.name.trim(),
        'category': bill.category,
        'amount': bill.amount,
        'dueDate': bill.dueDate.toIso8601String(),
        'repeat': bill.repeat,
        'reminder': bill.reminder,
        'reminderDate': bill.reminderDate?.toIso8601String(),
        'notes': bill.notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Delete bill
  Future<void> deleteBill(String billId) async {
    final ref = _billsCollection.doc(billId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);

      if (!snapshot.exists) {
        return;
      }

      final bill = BillModel.fromFirestore(snapshot);

      // Preserve financial transaction history
      if (bill.isPaid) {
        throw StateError(
          'Mark this bill as unpaid before deleting',
        );
      }

      transaction.delete(ref);
    });
  }

  // Mark bill as paid and create expense
  Future<void> markAsPaid(
    String billId, {
    String paymentMethod = 'Bank Account',
    String? expenseCategoryId,
    DateTime? paymentDate,
  }) async {
    final uid = userId;

    final userRef = _userDoc(uid);

    final billRef = userRef.collection('bills').doc(billId);

    // Fixed transaction ID prevents duplicates
    final expenseId = 'bill_payment_$billId';

    final expenseRef = userRef.collection('transactions').doc(expenseId);

    final paidAt = paymentDate ?? DateTime.now();

    final method = paymentMethod.trim();

    if (method.isEmpty) {
      throw ArgumentError(
        'Payment method is required',
      );
    }

    await _firestore.runTransaction((transaction) async {
      final billSnapshot = await transaction.get(billRef);

      final expenseSnapshot = await transaction.get(expenseRef);

      if (!billSnapshot.exists) {
        throw StateError('Bill not found');
      }

      final bill = BillModel.fromFirestore(billSnapshot);

      _validateBill(bill);

      // Prevent duplicate payments
      if (bill.isPaid) {
        return;
      }

      if (expenseSnapshot.exists) {
        throw StateError(
          'An expense already exists for this bill',
        );
      }

      final categoryId = expenseCategoryId?.trim();

      if (categoryId == null || categoryId.isEmpty) {
        throw ArgumentError(
          'Select a valid expense category',
        );
      }

      // Create expense transaction
      transaction.set(expenseRef, {
        'id': expenseId,
        'userId': uid,
        'title': bill.name,
        'description': 'Bill Payment - ${bill.name}',
        'amount': bill.amount,
        'type': 'expense',
        'category': categoryId,
        'categoryId': categoryId,
        'date': Timestamp.fromDate(paidAt),
        'createdAt': Timestamp.fromDate(
          DateTime.now(),
        ),
        'updatedAt': FieldValue.serverTimestamp(),
        'paymentMethod': method,
        'notes': bill.notes.isEmpty
            ? 'Automatically generated bill payment'
            : bill.notes,
        'source': 'bill_payment',
        'billId': billId,
        'isAutomatic': true,
      });

      // Update bill payment status
      transaction.update(billRef, {
        'isPaid': true,
        'paidDate': paidAt.toIso8601String(),
        'paymentMethod': method,
        'expenseTransactionId': expenseId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Mark bill as unpaid and reverse expense
  Future<void> markAsUnpaid(String billId) async {
    final uid = userId;

    final userRef = _userDoc(uid);

    final billRef = userRef.collection('bills').doc(billId);

    await _firestore.runTransaction((transaction) async {
      final billSnapshot = await transaction.get(billRef);

      if (!billSnapshot.exists) {
        throw StateError('Bill not found');
      }

      final bill = BillModel.fromFirestore(billSnapshot);

      if (!bill.isPaid) {
        return;
      }

      final expenseId = bill.expenseTransactionId;

      if (expenseId != null && expenseId.isNotEmpty) {
        final expenseRef = userRef.collection('transactions').doc(expenseId);

        final expenseSnapshot = await transaction.get(expenseRef);

        if (expenseSnapshot.exists) {
          final data = expenseSnapshot.data()!;

          // Delete only the matching automatic expense
          if (data['source'] != 'bill_payment' || data['billId'] != billId) {
            throw StateError(
              'Linked expense does not match this bill',
            );
          }

          transaction.delete(expenseRef);
        }
      }

      // Reset bill payment information
      transaction.update(billRef, {
        'isPaid': false,
        'paidDate': null,
        'paymentMethod': null,
        'expenseTransactionId': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Get unpaid bills
  Stream<List<BillModel>> getUnpaidBills() {
    return getBills().map((bills) {
      return bills.where((bill) {
        return !bill.isPaid;
      }).toList();
    });
  }

  // Get paid bills
  Stream<List<BillModel>> getPaidBills() {
    return getBills().map((bills) {
      return bills.where((bill) {
        return bill.isPaid;
      }).toList();
    });
  }

  // Get overdue bills
  Stream<List<BillModel>> getOverdueBills() {
    return getBills().map((bills) {
      return bills.where((bill) {
        return bill.isOverdue;
      }).toList();
    });
  }

  // Get upcoming bills
  Stream<List<BillModel>> getUpcomingBills() {
    return getBills().map((bills) {
      return bills.where((bill) {
        return bill.isUpcoming;
      }).toList();
    });
  }

  // Get bills due within seven days
  Stream<List<BillModel>> getDueSoonBills() {
    return getBills().map((bills) {
      return bills.where((bill) {
        return bill.isDueSoon;
      }).toList();
    });
  }

  // Get active reminders
  Stream<List<BillModel>> getBillReminders() {
    return getBills().map((bills) {
      return bills.where((bill) {
        return bill.shouldRemind;
      }).toList();
    });
  }

  // Get total unpaid amount
  Stream<double> getOutstandingAmount() {
    return getUnpaidBills().map((bills) {
      return bills.fold<double>(
        0.0,
        (total, bill) => total + bill.amount,
      );
    });
  }

  // Get total paid amount
  Stream<double> getPaidAmount() {
    return getPaidBills().map((bills) {
      return bills.fold<double>(
        0.0,
        (total, bill) => total + bill.amount,
      );
    });
  }
}
