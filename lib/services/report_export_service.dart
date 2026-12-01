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
  // CSV EXPORT
  // =====================================

  String escapeCsv(String value) {
    var safeValue = value;

    if (RegExp(r'^[=+\-@\t\r\n]').hasMatch(safeValue)) {
      safeValue = "'$safeValue";
    }

    return '"${safeValue.replaceAll('"', '""')}"';
  }

  Future<void> exportCsv(ReportData report) async {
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

    buffer.writeln();
    buffer.writeln('Summary,Amount');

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

    final bytes = Uint8List.fromList(
      utf8.encode('\uFEFF${buffer.toString()}'),
    );

    final fileName =
        'SmartSpent_${DateFormat('yyyy_MM').format(report.month)}.csv';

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

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(30),
        header: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.only(
              bottom: 15,
            ),
            child: pw.Text(
              'SmartSpent',
              style: pw.TextStyle(
                color: green,
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          );
        },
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
          pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: lightGreen,
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Net Cash Flow'),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Rs. ${money.format(report.balance)}',
                  style: pw.TextStyle(
                    fontSize: 28,
                    color: green,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Financial Summary',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          summaryRow(
            'Total Income',
            'Rs. ${money.format(report.totalIncome)}',
          ),
          summaryRow(
            'Total Expenses',
            'Rs. ${money.format(report.totalExpenses)}',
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
          pw.Text(
            'Expense Categories',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          if (report.categoryTotals.isEmpty) pw.Text('No expenses recorded.'),
          ...report.categoryTotals.entries.map(
            (entry) => summaryRow(
              entry.key,
              'Rs. ${money.format(entry.value)}',
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Bill Payment Summary',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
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
          pw.Text(
            'Transaction History',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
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
        ],
      ),
    );

    return pdf.save();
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

    final fileName =
        'SmartSpent_${DateFormat('yyyy_MM').format(report.month)}.pdf';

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
}
