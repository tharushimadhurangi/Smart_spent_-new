import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rxdart/rxdart.dart';

import '../models/report_model.dart';

class ReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ==========================================
  // WATCH REPORT
  // ==========================================

  Stream<ReportData> watchReport(DateTime month) {
    return _auth.authStateChanges().switchMap<ReportData>(
      (user) {
        if (user == null) {
          return Stream<ReportData>.error(
            StateError(
              'Please log in to view reports.',
            ),
          );
        }

        return _watchUserReport(
          user.uid,
          month,
        );
      },
    );
  }

  // ==========================================
  // USER MONTHLY REPORT
  // ==========================================

  Stream<ReportData> _watchUserReport(
    String userId,
    DateTime month,
  ) {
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

    final userRef = _firestore.collection('users').doc(userId);

    // Real-time transaction stream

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
        .orderBy(
          'date',
          descending: true,
        )
        .snapshots()
        .map<List<ReportTransaction>>(
      (snapshot) {
        return snapshot.docs
            .map(
              ReportTransaction.fromFirestore,
            )
            .where(
              (item) => item.isIncome || item.isExpense,
            )
            .toList();
      },
    );

    // Real-time bills stream

    final billsStream =
        userRef.collection('bills').snapshots().map<List<ReportBill>>(
      (snapshot) {
        return snapshot.docs
            .map(
              ReportBill.fromFirestore,
            )
            .toList();
      },
    );

    // Combine transactions and bills

    return Rx.combineLatest2<List<ReportTransaction>, List<ReportBill>,
        ReportData>(
      transactionsStream,
      billsStream,
      (transactions, allBills) {
        final monthlyBills = _filterMonthlyBills(
          allBills,
          startDate,
          endDate,
        );

        final reminders = _getUpcomingReminders(
          allBills,
        );

        return ReportData(
          month: startDate,
          transactions: transactions,
          bills: monthlyBills,
          upcomingReminders: reminders,
        );
      },
    );
  }

  // ==========================================
  // FILTER MONTHLY BILLS
  // ==========================================

  List<ReportBill> _filterMonthlyBills(
    List<ReportBill> bills,
    DateTime startDate,
    DateTime endDate,
  ) {
    final result = bills.where((bill) {
      return !bill.dueDate.isBefore(startDate) &&
          bill.dueDate.isBefore(endDate);
    }).toList();

    result.sort(
      (a, b) => a.dueDate.compareTo(b.dueDate),
    );

    return result;
  }

  // ==========================================
  // UPCOMING BILL REMINDERS
  // ==========================================

  List<ReportBill> _getUpcomingReminders(
    List<ReportBill> bills,
  ) {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final next30Days = DateTime(
      today.year,
      today.month,
      today.day + 30,
    );

    final reminders = bills.where((bill) {
      if (bill.isPaid || bill.reminderDate == null) {
        return false;
      }

      final reminderDate = bill.reminderDate!;

      return !reminderDate.isBefore(today) && reminderDate.isBefore(next30Days);
    }).toList();

    reminders.sort(
      (a, b) => a.reminderDate!.compareTo(b.reminderDate!),
    );

    return reminders;
  }

  // ==========================================
  // WATCH CURRENT MONTH REPORT
  // ==========================================

  Stream<ReportData> watchCurrentMonthReport() {
    return watchReport(DateTime.now());
  }

  // ==========================================
  // GET REPORT ONCE
  // ==========================================

  Future<ReportData> getReport(
    DateTime month,
  ) async {
    return watchReport(month).first;
  }

  // ==========================================
  // WATCH OVERDUE BILLS
  // ==========================================

  Stream<List<ReportBill>> watchOverdueBills() {
    return _auth.authStateChanges().switchMap<List<ReportBill>>(
      (user) {
        if (user == null) {
          return Stream<List<ReportBill>>.value(
            <ReportBill>[],
          );
        }

        return _firestore
            .collection('users')
            .doc(user.uid)
            .collection('bills')
            .snapshots()
            .map((snapshot) {
          final bills = snapshot.docs
              .map(ReportBill.fromFirestore)
              .where((bill) => bill.isOverdue)
              .toList();

          bills.sort(
            (a, b) => a.dueDate.compareTo(b.dueDate),
          );

          return bills;
        });
      },
    );
  }

  // ==========================================
  // WATCH OUTSTANDING BILL AMOUNT
  // ==========================================

  Stream<double> watchOutstandingBillAmount() {
    return _auth.authStateChanges().switchMap<double>(
      (user) {
        if (user == null) {
          return Stream<double>.value(0.0);
        }

        return _firestore
            .collection('users')
            .doc(user.uid)
            .collection('bills')
            .snapshots()
            .map((snapshot) {
          return snapshot.docs
              .map(ReportBill.fromFirestore)
              .where((bill) => !bill.isPaid)
              .fold<double>(
                0.0,
                (total, bill) => total + bill.amount,
              );
        });
      },
    );
  }
}
