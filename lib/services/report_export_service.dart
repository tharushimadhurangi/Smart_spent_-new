import 'dart:convert';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_saver/file_saver.dart';

import '../models/report_model.dart';

class ReportExportService {
  final NumberFormat money = NumberFormat('#,##0.00', 'en_US');

  final DateFormat dateFormat = DateFormat('dd/MM/yyyy');

  static final PdfColor green = PdfColor.fromHex('#477A3C');

  static final PdfColor darkGreen = PdfColor.fromHex('#24492F');

  static final PdfColor lightGreen = PdfColor.fromHex('#EAF5E3');

  static final PdfColor incomeColor = PdfColor.fromHex('#16834A');

  static final PdfColor expenseColor = PdfColor.fromHex('#D63737');

  // ==========================================
  // CURRENCY FORMAT
  // ==========================================

  String formatCurrency(num amount) {
    return 'LKR ${money.format(amount.toDouble())}';
  }

  // ==========================================
  // FILE NAME
  // ==========================================

  String reportFileName(
    ReportData report,
    String extension,
  ) {
    final month = DateFormat('yyyy_MM').format(report.month);

    return 'SmartSpent_$month.$extension';
  }

  // ==========================================
  // CSV SECURITY
  // ==========================================

  String escapeCsv(String value) {
    var safeValue = value;

    if (RegExp(r'^\s*[=+\-@]|^[\t\r\n]').hasMatch(safeValue)) {
      safeValue = "'$safeValue";
    }

    return '"${safeValue.replaceAll('"', '""')}"';
  }

  // ==========================================
  // GENERATE CSV
  // ==========================================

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

    buffer.writeln();
    buffer.writeln('Financial Summary,Amount');

    buffer.writeln(
      'Total Income,'
      '${report.totalIncome.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Total Expenses,'
      '${report.totalExpenses.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Net Balance,'
      '${report.balance.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Savings Rate (%),'
      '${report.savingsRate.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Financial Health,'
      '${escapeCsv(report.healthStatus)}',
    );

    buffer.writeln();
    buffer.writeln('Expense Category,Amount');

    for (final entry in report.categoryTotals.entries) {
      buffer.writeln([
        escapeCsv(entry.key),
        entry.value.toStringAsFixed(2),
      ].join(','));
    }

    buffer.writeln();
    buffer.writeln('Bill Summary,Value');

    buffer.writeln(
      'Paid Bills,${report.paidBills}',
    );

    buffer.writeln(
      'Unpaid Bills,${report.unpaidBills}',
    );

    buffer.writeln(
      'Paid Amount,'
      '${report.paidBillAmount.toStringAsFixed(2)}',
    );

    buffer.writeln(
      'Unpaid Amount,'
      '${report.unpaidBillAmount.toStringAsFixed(2)}',
    );

    buffer.writeln();
    buffer.writeln(
      'Bill Name,Category,Due Date,Amount,Status',
    );

    for (final bill in report.bills) {
      buffer.writeln([
        escapeCsv(bill.name),
        escapeCsv(bill.category),
        escapeCsv(dateFormat.format(bill.dueDate)),
        bill.amount.toStringAsFixed(2),
        bill.isPaid ? 'Paid' : 'Unpaid',
      ].join(','));
    }

    buffer.writeln();
    buffer.writeln(
      'Upcoming Reminder,Due Date,Amount',
    );

    for (final bill in report.upcomingReminders) {
      buffer.writeln([
        escapeCsv(bill.name),
        escapeCsv(dateFormat.format(bill.dueDate)),
        bill.amount.toStringAsFixed(2),
      ].join(','));
    }

    return Uint8List.fromList(
      utf8.encode('\uFEFF${buffer.toString()}'),
    );
  }

  // ==========================================
  // EXPORT CSV
  // ==========================================

  Future<void> exportCsv(ReportData report) async {
    final bytes = generateCsv(report);
    final fileName = reportFileName(report, 'csv');

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'text/csv',
            name: fileName,
          ),
        ],
        fileNameOverrides: [fileName],
        text: 'SmartSpent Monthly Financial Report',
        downloadFallbackEnabled: true,
      ),
    );
  }

  // ==========================================
  // GENERATE COMPLETE PDF REPORT
  // ==========================================

  Future<Uint8List> generatePdf(
    ReportData report,
  ) async {
    final pdf = pw.Document();

    final regularFont = await PdfGoogleFonts.notoSansRegular();

    final boldFont = await PdfGoogleFonts.notoSansBold();

    final generatedAt = DateTime.now();

    final double maximumAmount = report.totalIncome > report.totalExpenses
        ? report.totalIncome
        : report.totalExpenses;

    final int? healthScore = report.financialHealthScore;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,

        margin: const pw.EdgeInsets.all(30),

        maxPages: 500,

        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
        ),

        // ======================================
        // PAGE HEADER
        // ======================================

        header: (context) {
          return pw.Column(
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'SmartSpent',
                    style: pw.TextStyle(
                      color: darkGreen,
                      fontSize: 25,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'FINANCIAL REPORT',
                    style: pw.TextStyle(
                      color: green,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(color: green),
              pw.SizedBox(height: 12),
            ],
          );
        },

        // ======================================
        // PAGE FOOTER
        // ======================================

        footer: (context) {
          return pw.Column(
            children: [
              pw.Divider(
                color: PdfColors.grey300,
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'SmartSpent | Confidential',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'Page ${context.pageNumber} '
                    'of ${context.pagesCount}',
                    style: const pw.TextStyle(
                      fontSize: 8,
                    ),
                  ),
                ],
              ),
            ],
          );
        },

        build: (context) => [
          // ====================================
          // REPORT TITLE
          // ====================================

          pw.Text(
            'Monthly Financial Report',
            style: pw.TextStyle(
              color: darkGreen,
              fontSize: 23,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 7),

          pw.Text(
            DateFormat('MMMM yyyy').format(report.month),
            style: const pw.TextStyle(
              color: PdfColors.grey700,
              fontSize: 13,
            ),
          ),

          pw.SizedBox(height: 22),

          // ====================================
          // 01. FINANCIAL SUMMARY
          // ====================================

          sectionTitle(
            '01. Financial Summary',
            green,
          ),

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
                  'Net Balance',
                  style: const pw.TextStyle(
                    fontSize: 12,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  formatCurrency(report.balance),
                  style: pw.TextStyle(
                    fontSize: 28,
                    color: report.balance >= 0 ? green : expenseColor,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 12),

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

          pw.SizedBox(height: 12),

          summaryRow(
            'Savings Rate',
            report.totalIncome > 0
                ? '${report.savingsRate.toStringAsFixed(2)}%'
                : 'Not available',
          ),

          summaryRow(
            'Total Transactions',
            '${report.transactions.length}',
          ),

          pw.SizedBox(height: 22),

          // ====================================
          // 02. INCOME VS EXPENSES CHART
          // ====================================

          sectionTitle(
            '02. Income vs Expenses',
            green,
          ),

          chartBar(
            title: 'Total Income',
            amount: report.totalIncome,
            maximum: maximumAmount,
            color: incomeColor,
          ),

          pw.SizedBox(height: 15),

          chartBar(
            title: 'Total Expenses',
            amount: report.totalExpenses,
            maximum: maximumAmount,
            color: expenseColor,
          ),

          pw.SizedBox(height: 22),

          // ====================================
          // 03. EXPENSE CATEGORY BREAKDOWN
          // ====================================

          sectionTitle(
            '03. Expense Category Breakdown',
            green,
          ),

          if (report.categoryTotals.isEmpty)
            pw.Text('No expenses recorded.')
          else ...[
            ...report.categoryTotals.entries.map(
              (entry) => pw.Padding(
                padding: const pw.EdgeInsets.only(
                  bottom: 12,
                ),
                child: chartBar(
                  title: entry.key,
                  amount: entry.value,
                  maximum: report.totalExpenses,
                  color: green,
                  showPercentage: true,
                ),
              ),
            ),
          ],

          pw.SizedBox(height: 22),

          // ====================================
          // 04. DAILY CASH FLOW
          // ====================================

          sectionTitle(
            '04. Daily Cash Flow',
            green,
          ),

          dailyCashFlowChart(report),

          pw.SizedBox(height: 22),

          // ====================================
          // 05. FINANCIAL HEALTH
          // ====================================

          sectionTitle(
            '05. Financial Health',
            green,
          ),

          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: lightGreen,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  healthScore == null
                      ? 'Not enough data'
                      : '$healthScore / 100',
                  style: pw.TextStyle(
                    color: green,
                    fontSize: 25,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  report.healthStatus,
                  style: pw.TextStyle(
                    color: darkGreen,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (healthScore != null) ...[
                  pw.SizedBox(height: 12),
                  progressBar(
                    healthScore / 100,
                    green,
                  ),
                ],
              ],
            ),
          ),

          pw.SizedBox(height: 22),

          // ====================================
          // 06. BILL PAYMENT OVERVIEW
          // ====================================

          sectionTitle(
            '06. Bill Payment Overview',
            green,
          ),

          summaryRow(
            'Total Bills',
            '${report.bills.length}',
          ),

          summaryRow(
            'Paid Bills',
            '${report.paidBills}',
          ),

          summaryRow(
            'Unpaid Bills',
            '${report.unpaidBills}',
          ),

          summaryRow(
            'Paid Amount',
            formatCurrency(report.paidBillAmount),
          ),

          summaryRow(
            'Unpaid Amount',
            formatCurrency(report.unpaidBillAmount),
          ),

          if (report.bills.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            progressBar(
              report.paidBills / report.bills.length,
              incomeColor,
            ),
            pw.SizedBox(height: 7),
            pw.Text(
              '${(report.paidBills / report.bills.length * 100).toStringAsFixed(1)}% of bills paid',
              style: const pw.TextStyle(
                fontSize: 10,
              ),
            ),
          ],

          pw.SizedBox(height: 22),

          // ====================================
          // 07. BILL DETAILS
          // ====================================

          sectionTitle(
            '07. Monthly Bill Details',
            green,
          ),

          if (report.bills.isEmpty)
            pw.Text('No bills recorded.')
          else
            reportTable(
              headers: [
                'Bill Name',
                'Category',
                'Due Date',
                'Amount (LKR)',
                'Status',
              ],
              rows: report.bills.map((bill) {
                return [
                  bill.name,
                  bill.category,
                  dateFormat.format(bill.dueDate),
                  money.format(bill.amount),
                  bill.isPaid ? 'Paid' : 'Unpaid',
                ];
              }).toList(),
            ),

          pw.SizedBox(height: 22),

          // ====================================
          // 08. UPCOMING REMINDERS
          // ====================================

          sectionTitle(
            '08. Upcoming Reminders',
            green,
          ),

          pw.Text(
            'Upcoming payments from the report data.',
            style: const pw.TextStyle(
              color: PdfColors.grey700,
              fontSize: 10,
            ),
          ),

          pw.SizedBox(height: 10),

          if (report.upcomingReminders.isEmpty)
            pw.Text('No upcoming reminders.')
          else
            reportTable(
              headers: [
                'Bill Name',
                'Reminder Date',
                'Due Date',
                'Amount (LKR)',
              ],
              rows: report.upcomingReminders.map(
                (bill) {
                  return [
                    bill.name,
                    dateFormat.format(
                      bill.reminderDate ?? bill.dueDate,
                    ),
                    dateFormat.format(bill.dueDate),
                    money.format(bill.amount),
                  ];
                },
              ).toList(),
            ),

          pw.SizedBox(height: 22),

          // ====================================
          // 09. FULL TRANSACTION HISTORY
          // ====================================

          sectionTitle(
            '09. Transaction History',
            green,
          ),

          if (report.transactions.isEmpty)
            pw.Text('No transactions recorded.')
          else
            reportTable(
              headers: [
                'Date',
                'Description',
                'Type',
                'Category',
                'Amount (LKR)',
              ],
              rows: report.transactions.map(
                (item) {
                  return [
                    dateFormat.format(item.date),
                    item.description,
                    item.type,
                    item.category,
                    money.format(item.amount),
                  ];
                },
              ).toList(),
            ),

          pw.SizedBox(height: 22),

          // ====================================
          // 10. FINAL SUMMARY
          // ====================================

          sectionTitle(
            '10. Final Summary',
            green,
          ),

          summaryRow(
            'Total Income',
            formatCurrency(report.totalIncome),
          ),

          summaryRow(
            'Total Expenses',
            formatCurrency(report.totalExpenses),
          ),

          pw.Divider(color: PdfColors.grey300),

          summaryRow(
            'Net Balance',
            formatCurrency(report.balance),
          ),

          pw.SizedBox(height: 20),

          pw.Text(
            'Generated on: '
            '${DateFormat('dd/MM/yyyy hh:mm a').format(generatedAt)}',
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

  // ==========================================
  // DAILY CASH FLOW CHART
  // ==========================================

  pw.Widget dailyCashFlowChart(
    ReportData report,
  ) {
    final incomes = report.dailyTotals('income');
    final expenses = report.dailyTotals('expense');

    double maximum = 0.0;

    for (final amount in [...incomes, ...expenses]) {
      if (amount > maximum) {
        maximum = amount;
      }
    }

    if (maximum <= 0) {
      return pw.Text('No cash flow recorded.');
    }

    const double chartHeight = 110.0;

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Container(
                width: 9,
                height: 9,
                color: incomeColor,
              ),
              pw.SizedBox(width: 5),
              pw.Text('Income'),
              pw.SizedBox(width: 18),
              pw.Container(
                width: 9,
                height: 9,
                color: expenseColor,
              ),
              pw.SizedBox(width: 5),
              pw.Text('Expenses'),
            ],
          ),
          pw.SizedBox(height: 15),
          pw.Text(
            'Daily maximum: ${formatCurrency(maximum)}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: List.generate(
              report.daysInMonth,
              (index) {
                final incomeHeight =
                    (incomes[index] / maximum).clamp(0.0, 1.0).toDouble() *
                        chartHeight;

                final expenseHeight =
                    (expenses[index] / maximum).clamp(0.0, 1.0).toDouble() *
                        chartHeight;

                return pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Container(
                        height: chartHeight,
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.center,
                          crossAxisAlignment: pw.CrossAxisAlignment.end,
                          children: [
                            pw.Container(
                              width: 4,
                              height: incomeHeight,
                              color: incomeColor,
                            ),
                            pw.SizedBox(width: 1),
                            pw.Container(
                              width: 4,
                              height: expenseHeight,
                              color: expenseColor,
                            ),
                          ],
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        '${index + 1}',
                        style: const pw.TextStyle(
                          fontSize: 6,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Day of Month',
            style: const pw.TextStyle(
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HORIZONTAL CHART BAR
  // ==========================================

  pw.Widget chartBar({
    required String title,
    required double amount,
    required double maximum,
    required PdfColor color,
    bool showPercentage = false,
  }) {
    final double ratio =
        maximum <= 0 ? 0.0 : (amount / maximum).clamp(0.0, 1.0).toDouble();

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Text(
                title,
                style: const pw.TextStyle(
                  fontSize: 11,
                ),
              ),
            ),
            pw.Text(
              formatCurrency(amount),
              style: pw.TextStyle(
                color: color,
                fontWeight: pw.FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 7),
        progressBar(ratio, color),
        if (showPercentage) ...[
          pw.SizedBox(height: 4),
          pw.Text(
            '${(ratio * 100).toStringAsFixed(2)}%',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ],
    );
  }

  // ==========================================
  // PROGRESS BAR
  // ==========================================

  pw.Widget progressBar(
    double value,
    PdfColor color,
  ) {
    final double ratio = value.clamp(0.0, 1.0).toDouble();

    return pw.LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints!.maxWidth;

        return pw.Container(
          height: 12,
          width: width,
          decoration: pw.BoxDecoration(
            color: PdfColors.grey200,
            borderRadius: pw.BorderRadius.circular(5),
          ),
          child: pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Container(
              height: 12,
              width: width * ratio,
              decoration: pw.BoxDecoration(
                color: color,
                borderRadius: pw.BorderRadius.circular(5),
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // REPORT TABLE
  // ==========================================

  pw.Widget reportTable({
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    final Map<int, pw.Alignment> alignments = {};

    for (int i = 0; i < headers.length; i++) {
      if (headers[i].contains('Amount')) {
        alignments[i] = pw.Alignment.centerRight;
      }
    }

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerDecoration: pw.BoxDecoration(
        color: darkGreen,
      ),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontWeight: pw.FontWeight.bold,
        fontSize: 9,
      ),
      cellStyle: const pw.TextStyle(
        fontSize: 9,
      ),
      cellPadding: const pw.EdgeInsets.all(7),
      cellAlignments: alignments,
      oddRowDecoration: const pw.BoxDecoration(
        color: PdfColors.grey100,
      ),
      border: pw.TableBorder.all(
        color: PdfColors.grey300,
        width: 0.5,
      ),
    );
  }

  // ==========================================
  // SECTION TITLE
  // ==========================================

  pw.Widget sectionTitle(
    String title,
    PdfColor color,
  ) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(
        bottom: 12,
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          color: color,
          fontSize: 16,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  // ==========================================
  // FINANCIAL CARD
  // ==========================================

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
            formatCurrency(amount),
            style: pw.TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SUMMARY ROW
  // ==========================================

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
          pw.SizedBox(width: 10),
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

  // ==========================================
  // DOWNLOAD PDF
  // ==========================================

  Future<void> exportPdf(
    ReportData report,
  ) async {
    final bytes = await generatePdf(report);

    final name = reportFileName(report, 'pdf');

    await FileSaver.instance.saveFile(
      name: name.replaceFirst(
        RegExp(r'\.pdf$'),
        '',
      ),
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  // ==========================================
  // PRINT / PREVIEW PDF
  // ==========================================

  Future<void> previewPdf(
    ReportData report,
  ) async {
    final bytes = await generatePdf(report);

    await Printing.layoutPdf(
      onLayout: (format) async => bytes,
      name: reportFileName(report, 'pdf'),
    );
  }

  Future<void> printReport(
    ReportData report,
  ) async {
    await previewPdf(report);
  }

  // ==========================================
  // SHARE PDF
  // ==========================================

  Future<void> shareReport(
    ReportData report,
  ) async {
    final bytes = await generatePdf(report);

    await Printing.sharePdf(
      bytes: bytes,
      filename: reportFileName(report, 'pdf'),
    );
  }

  // ==========================================
  // PNG EXPORT
  // ==========================================

  Future<void> exportPng(
    ReportData report,
  ) async {
    final pdfBytes = await generatePdf(report);

    final files = <XFile>[];
    final fileNames = <String>[];

    final month = DateFormat('yyyy_MM').format(report.month);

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

  // ==========================================
  // SHARE CSV
  // ==========================================

  Future<void> shareCsv(
    ReportData report,
  ) async {
    await exportCsv(report);
  }

  // ==========================================
  // SHARE PNG
  // ==========================================

  Future<void> sharePng(
    ReportData report,
  ) async {
    await exportPng(report);
  }
}
