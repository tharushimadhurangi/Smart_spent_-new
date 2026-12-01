import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rxdart/rxdart.dart';

import '../models/report_model.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<ReportData> watchReport(DateTime month) {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream<ReportData>.error(
        StateError('Please log in to view reports.'),
      );
    }

    final startDate = DateTime(
      month.year,
      month.month,
      1,
    );

    final endDate = DateTime(
      month.year,
      month.month + 1,
      1,
    );

    final userRef = _firestore.collection('users').doc(user.uid);

    // Real-time transactions

    final transactionsStream = userRef
        .collection('transactions')
        .where(
          'date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate),
        )
        .where(
          'date',
          isLessThan: Timestamp.fromDate(endDate),
        )
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => ReportTransaction.fromFirestore(doc),
              )
              .where(
                (item) => item.isIncome || item.isExpense,
              )
              .toList(),
        );

    // Real-time bills

    final billsStream = userRef.collection('bills').snapshots().map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => ReportBill.fromFirestore(doc),
              )
              .toList(),
        );

    // Combine transactions and bills

    return Rx.combineLatest2<List<ReportTransaction>, List<ReportBill>,
        ReportData>(
      transactionsStream,
      billsStream,
      (transactions, allBills) {
        final monthlyBills = allBills.where((bill) {
          return !bill.dueDate.isBefore(startDate) &&
              bill.dueDate.isBefore(endDate);
        }).toList();

        monthlyBills.sort(
          (a, b) => a.dueDate.compareTo(b.dueDate),
        );

        final now = DateTime.now();

        final today = DateTime(
          now.year,
          now.month,
          now.day,
        );

        final next30Days = today.add(
          const Duration(days: 30),
        );

        final reminders = allBills.where((bill) {
          final reminderDate = bill.reminderDate ?? bill.dueDate;

          return !bill.isPaid &&
              !reminderDate.isBefore(today) &&
              reminderDate.isBefore(next30Days);
        }).toList();

        reminders.sort((a, b) {
          final first = a.reminderDate ?? a.dueDate;
          final second = b.reminderDate ?? b.dueDate;

          return first.compareTo(second);
        });

        return ReportData(
          month: startDate,
          transactions: transactions,
          bills: monthlyBills,
          upcomingReminders: reminders,
        );
      },
    );
  }
}
