import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/report_model.dart';

class ReportExportService {
  final NumberFormat money = NumberFormat('#,##0.00');

  final DateFormat dateFormat = DateFormat('dd/MM/yyyy');

  // =====================================
  // FILE NAME
  // =====================================

  String reportFileName(
    ReportData report,
    String extension,
  ) {
    final month = DateFormat('yyyy_MM').format(report.month);

    return 'SmartSpent_$month.$extension';
  }

  // =====================================
  // CSV SECURITY
  // =====================================

  String escapeCsv(String value) {
    var safeValue = value;

    if (RegExp(r'^[=+\-@\t\r\n]').hasMatch(safeValue)) {
      safeValue = "'$safeValue";
    }

    return '"${safeValue.replaceAll('"', '""')}"';
  }

  // =====================================
  // GENERATE CSV
  // =====================================

  Uint8List generateCsv(ReportData report) {
    final buffer = StringBuffer();

    buffer.writeln(
      'Date,Description,Type,Category,Amount',
    );

    for (final item in report.transactions) {
      buffer.writeln([
        escapeCsv(dateFormat.format(item.date)),
        escapeCsv(item.description),
        escapeCsv(item.type),
        escapeCsv(item.category),
        item.amount.toStringAsFixed(2),
      ].join(','));
    }

    // Financial Summary

    buffer.writeln();
    buffer.writeln('Financial Summary,Amount');

    buffer.writeln(
      'Total Income,${report.totalIncome.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Total Expenses,${report.totalExpenses.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Net Cash Flow,${report.balance.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Savings Rate (%),${report.savingsRate.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Financial Health,${escapeCsv(report.healthStatus)}',
    );

    // Expense Categories

    buffer.writeln();
    buffer.writeln('Expense Category,Amount');

    for (final entry in report.categoryTotals.entries) {
      buffer.writeln([
        escapeCsv(entry.key),
        entry.value.toStringAsFixed(2),
      ].join(','));
    }

    // Bills Summary

    buffer.writeln();
    buffer.writeln('Bill Summary,Value');

    buffer.writeln(
      'Paid Bills,${report.paidBills}',
    );

    buffer.writeln(
      'Unpaid Bills,${report.unpaidBills}',
    );

    buffer.writeln(
      'Paid Amount,${report.paidBillAmount.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Unpaid Amount,${report.unpaidBillAmount.toStringAsFixed(2)}',
    );

    return Uint8List.fromList(
      utf8.encode('\uFEFF${buffer.toString()}'),
    );
  }

  // =====================================
  // CSV EXPORT / SHARE
  // =====================================

  Future<void> exportCsv(ReportData report) async {
    final bytes = generateCsv(report);

    final fileName = reportFileName(report, 'csv');

    final file = XFile.fromData(
      bytes,
      mimeType: 'text/csv',
      name: fileName,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [fileName],
        text: 'SmartSpent Monthly Financial Report',
        downloadFallbackEnabled: true,
      ),
    );
  }

  // =====================================
  // GENERATE PDF
  // =====================================

  Future<Uint8List> generatePdf(
    ReportData report,
  ) async {
    final pdf = pw.Document();

    final green = PdfColor.fromHex('#31551C');

    final lightGreen = PdfColor.fromHex('#EAF5DD');

    final incomeColor = PdfColor.fromHex('#388E3C');

    final expenseColor = PdfColor.fromHex('#D32F2F');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(30),

        // =====================================
        // HEADER
        // =====================================

        header: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.only(
              bottom: 15,
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'SmartSpent',
                  style: pw.TextStyle(
                    color: green,
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Financial Report',
                  style: const pw.TextStyle(
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          );
        },

        // =====================================
        // FOOTER
        // =====================================

        footer: (context) {
          return pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'SmartSpent Financial Report',
                style: const pw.TextStyle(
                  fontSize: 9,
                ),
              ),
              pw.Text(
                'Page ${context.pageNumber} '
                'of ${context.pagesCount}',
                style: const pw.TextStyle(
                  fontSize: 9,
                ),
              ),
            ],
          );
        },

        // =====================================
        // REPORT CONTENT
        // =====================================

        build: (context) => [
          pw.Text(
            'Monthly Financial Report',
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 8),

          pw.Text(
            DateFormat('MMMM yyyy').format(report.month),
          ),

          pw.SizedBox(height: 20),

          // =====================================
          // NET CASH FLOW CARD
          // =====================================

          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: lightGreen,
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Net Cash Flow',
                  style: const pw.TextStyle(
                    fontSize: 13,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Rs. ${money.format(report.balance)}',
                  style: pw.TextStyle(
                    fontSize: 28,
                    color: report.balance >= 0 ? green : expenseColor,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 15),

          // =====================================
          // INCOME AND EXPENSE CARDS
          // =====================================

          pw.Row(
            children: [
              pw.Expanded(
                child: financialCard(
                  'Total Income',
                  report.totalIncome,
                  incomeColor,
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: financialCard(
                  'Total Expenses',
                  report.totalExpenses,
                  expenseColor,
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 20),

          // =====================================
          // FINANCIAL SUMMARY
          // =====================================

          sectionTitle(
            'Financial Summary',
            green,
          ),

          summaryRow(
            'Total Income',
            'Rs. ${money.format(report.totalIncome)}',
          ),

          summaryRow(
            'Total Expenses',
            'Rs. ${money.format(report.totalExpenses)}',
          ),

          summaryRow(
            'Net Cash Flow',
            'Rs. ${money.format(report.balance)}',
          ),

          summaryRow(
            'Savings Rate',
            report.totalIncome > 0
                ? '${report.savingsRate.toStringAsFixed(1)}%'
                : 'Not available',
          ),

          summaryRow(
            'Financial Health',
            report.healthStatus,
          ),

          pw.SizedBox(height: 20),

          // =====================================
          // EXPENSE CATEGORIES
          // =====================================

          sectionTitle(
            'Expense Categories',
            green,
          ),

          if (report.categoryTotals.isEmpty) pw.Text('No expenses recorded.'),

          ...report.categoryTotals.entries.map(
            (entry) => summaryRow(
              entry.key,
              'Rs. ${money.format(entry.value)}',
            ),
          ),

          pw.SizedBox(height: 20),

          // =====================================
          // BILL PAYMENT SUMMARY
          // =====================================

          sectionTitle(
            'Bill Payment Summary',
            green,
          ),

          summaryRow(
            'Paid Bills',
            report.paidBills.toString(),
          ),

          summaryRow(
            'Unpaid Bills',
            report.unpaidBills.toString(),
          ),

          summaryRow(
            'Paid Amount',
            'Rs. ${money.format(report.paidBillAmount)}',
          ),

          summaryRow(
            'Unpaid Amount',
            'Rs. ${money.format(report.unpaidBillAmount)}',
          ),

          pw.SizedBox(height: 20),

          // =====================================
          // TRANSACTION HISTORY
          // =====================================

          sectionTitle(
            'Transaction History',
            green,
          ),

          if (report.transactions.isEmpty)
            pw.Text('No transactions recorded.')
          else
            pw.TableHelper.fromTextArray(
              headers: [
                'Date',
                'Description',
                'Type',
                'Category',
                'Amount',
              ],
              data: report.transactions.map((item) {
                return [
                  dateFormat.format(item.date),
                  item.description,
                  item.type,
                  item.category,
                  money.format(item.amount),
                ];
              }).toList(),
              headerDecoration: pw.BoxDecoration(
                color: green,
              ),
              headerStyle: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              cellStyle: const pw.TextStyle(
                fontSize: 9,
              ),
              cellPadding: const pw.EdgeInsets.all(7),
              oddRowDecoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
              ),
            ),

          pw.SizedBox(height: 20),

          // =====================================
          // REPORT GENERATED DATE
          // =====================================

          pw.Divider(
            color: PdfColors.grey300,
          ),

          pw.Text(
            'Generated on: '
            '${DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.now())}',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  // =====================================
  // SECTION TITLE
  // =====================================

  pw.Widget sectionTitle(
    String title,
    PdfColor color,
  ) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(
        bottom: 10,
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 17,
          color: color,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  // =====================================
  // FINANCIAL CARD
  // =====================================

  pw.Widget financialCard(
    String title,
    double amount,
    PdfColor color,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(
              fontSize: 11,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Rs. ${money.format(amount)}',
            style: pw.TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // SUMMARY ROW
  // =====================================

  pw.Widget summaryRow(
    String title,
    String value,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(
        vertical: 7,
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(title),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // EXPORT PDF
  // =====================================

  Future<void> exportPdf(
    ReportData report,
  ) async {
    final bytes = await generatePdf(report);

    final fileName = reportFileName(report, 'pdf');

    await Printing.sharePdf(
      bytes: bytes,
      filename: fileName,
    );
  }

  // =====================================
  // PRINT / PREVIEW PDF
  // =====================================

  Future<void> previewPdf(
    ReportData report,
  ) async {
    final bytes = await generatePdf(report);

    await Printing.layoutPdf(
      onLayout: (format) async => bytes,
      name: 'SmartSpent Financial Report',
    );
  }

  // =====================================
  // PRINT REPORT
  // =====================================

  Future<void> printReport(
    ReportData report,
  ) async {
    await previewPdf(report);
  }

  // =====================================
  // PNG EXPORT / SHARE
  // =====================================

  Future<void> exportPng(
    ReportData report,
  ) async {
    final pdfBytes = await generatePdf(report);

    final files = <XFile>[];

    final fileNames = <String>[];

    final month = DateFormat('yyyy_MM').format(
      report.month,
    );

    int pageNumber = 1;

    await for (final page in Printing.raster(
      pdfBytes,
      dpi: 150,
    )) {
      final pngBytes = await page.toPng();

      final fileName = 'SmartSpent_${month}_Page_$pageNumber.png';

      files.add(
        XFile.fromData(
          pngBytes,
          mimeType: 'image/png',
          name: fileName,
        ),
      );

      fileNames.add(fileName);

      pageNumber++;
    }

    if (files.isEmpty) {
      throw StateError(
        'No report pages available.',
      );
    }

    await SharePlus.instance.share(
      ShareParams(
        files: files,
        fileNameOverrides: fileNames,
        text: 'SmartSpent Monthly Financial Report',
        downloadFallbackEnabled: true,
      ),
    );
  }

  // =====================================
  // SHARE PDF REPORT
  // =====================================

  Future<void> shareReport(
    ReportData report,
  ) async {
    await exportPdf(report);
  }

  // =====================================
  // SHARE CSV REPORT
  // =====================================

  Future<void> shareCsv(
    ReportData report,
  ) async {
    await exportCsv(report);
  }

  // =====================================
  // SHARE PNG REPORT
  // =====================================

  Future<void> sharePng(
    ReportData report,
  ) async {
    await exportPng(report);
  }
}
