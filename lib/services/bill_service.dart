import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/bill_model.dart';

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

  // User-specific bills collection
  CollectionReference<Map<String, dynamic>> get _billsCollection {
    return _firestore.collection('users').doc(userId).collection('bills');
  }

  // Generate new bill ID
  String generateBillId() {
    return _billsCollection.doc().id;
  }

  // Add new bill
  Future<void> addBill(BillModel bill) async {
    await _billsCollection.doc(bill.id).set(bill.toMap());
  }

  // Get real-time bills
  Stream<List<BillModel>> getBills() {
    return _billsCollection.orderBy('dueDate').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return BillModel.fromMap({
          ...doc.data(),
          'id': doc.id,
        });
      }).toList();
    });
  }

  // Update existing bill
  Future<void> updateBill(BillModel bill) async {
    await _billsCollection.doc(bill.id).update(bill.toMap());
  }

  // Delete bill
  Future<void> deleteBill(String billId) async {
    await _billsCollection.doc(billId).delete();
  }

  // Mark bill as paid
  Future<void> markAsPaid(String billId) async {
    await _billsCollection.doc(billId).update({
      'isPaid': true,
      'paidDate': DateTime.now().toIso8601String(),
    });
  }

  // Mark bill as unpaid
  Future<void> markAsUnpaid(String billId) async {
    await _billsCollection.doc(billId).update({
      'isPaid': false,
      'paidDate': null,
    });
  }
}
