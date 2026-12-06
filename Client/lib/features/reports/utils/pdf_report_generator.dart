import 'package:flutter/material.dart' show BuildContext, ScaffoldMessenger, SnackBar, Text;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../domain/entities/report_entity.dart';

class PdfReportGenerator {
  static String _sanitizeText(String text) {
    // Strips out any characters that are not basic printable ASCII or standard whitespace.
    // This is required to prevent PDF generation crashes due to unsupported font encodings (e.g. emojis or smart quotes).
    return text.replaceAll(RegExp(r'[^\x20-\x7E\n\r\t]'), '').trim();
  }

  static Future<void> generateAndExportApprovedReports(
    BuildContext context,
    List<ReportEntity> approvedReports,
  ) async {
    if (approvedReports.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No approved reports available to export PDF.')),
      );
      return;
    }

    try {
      pw.ImageProvider? logoImage;
      try {
        logoImage = await imageFromAssetBundle('assets/Hutech.jpeg');
      } catch (e) {
        try {
          logoImage = await imageFromAssetBundle('assets/logo.png');
        } catch (err) {
          print('Could not load logo asset for PDF: $err');
        }
      }

      final pdf = pw.Document();
      final now = DateTime.now();
      final generatedDateStr = DateFormat('MMM dd, yyyy - hh:mm a').format(now);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    if (logoImage != null)
                      pw.Container(
                        height: 60,
                        child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                      )
                    else
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'HUTECH SOLUTIONS',
                            style: pw.TextStyle(
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue900,
                            ),
                          ),
                          pw.Text(
                            'Track_me Workforce Management',
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.grey700,
                            ),
                          ),
                        ],
                      ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.green100,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(
                        'APPROVED REPORTS EXPORT',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.green900,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 1, color: PdfColors.grey300),
                pw.SizedBox(height: 12),
              ],
            );
          },
          footer: (pw.Context context) {
            return pw.Column(
              children: [
                pw.Divider(thickness: 0.5, color: PdfColors.grey300),
                pw.SizedBox(height: 6),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Confidential - Internal Administrative Use Only | Hutech Solutions',
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                    ),
                    pw.Text(
                      'Page ${context.pageNumber} of ${context.pagesCount}',
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                    ),
                  ],
                ),
              ],
            );
          },
          build: (pw.Context context) {
            return [
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: PdfColors.blue200),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'APPROVED EMPLOYEE REPORTS SUMMARY',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Generated on: $generatedDateStr',
                          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                    pw.Text(
                      'Total Approved: ${approvedReports.length}',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              ...approvedReports.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final report = entry.value;
                final reportDateStr = DateFormat('EEEE, MMM dd, yyyy').format(report.date);

                String empName = (report.employeeName != null && report.employeeName!.trim().isNotEmpty)
                    ? report.employeeName!.trim()
                    : '';

                if (empName.isEmpty || empName.toLowerCase() == 'employee') {
                  final titleMatch = RegExp(r'\((.*?)\)').firstMatch(report.title);
                  if (titleMatch != null && titleMatch.group(1) != null && titleMatch.group(1)!.trim().isNotEmpty) {
                    empName = titleMatch.group(1)!.trim();
                  }
                }

                if (empName.isEmpty || empName.toLowerCase() == 'employee') {
                  for (final line in report.workSummary.split('\n')) {
                    if (line.toLowerCase().contains('employee name:') || line.toLowerCase().contains('employee:')) {
                      final val = line.split(':').last.trim();
                      if (val.isNotEmpty && val.toLowerCase() != 'employee') {
                        empName = val;
                        break;
                      }
                    }
                  }
                }

                if (empName.isEmpty || empName.toLowerCase() == 'employee') {
                  empName = 'Hutech Employee';
                }

                final cleanTitle = _sanitizeText(report.title);
                final cleanEmpName = _sanitizeText(empName);
                final cleanSummary = _sanitizeText(report.workSummary);
                final cleanRemarks = report.remarks != null ? _sanitizeText(report.remarks!) : '';

                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 16),
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: PdfColors.grey300),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  '$idx. $cleanTitle',
                                  style: pw.TextStyle(
                                    fontSize: 11,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.black,
                                  ),
                                ),
                                pw.SizedBox(height: 3),
                                pw.Text(
                                  'Employee Name: $cleanEmpName',
                                  style: pw.TextStyle(
                                    fontSize: 10,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.blue800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.green100,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              'APPROVED',
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.green800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Report Date: $reportDateStr | Hours Worked: ${report.hoursWorked} hrs',
                        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Divider(thickness: 0.5, color: PdfColors.grey200),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'WORK SUMMARY & TASK DETAILS:',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey800,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        cleanSummary,
                        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey900),
                      ),
                      if (cleanRemarks.isNotEmpty) ...[
                        pw.SizedBox(height: 6),
                        pw.Text(
                          'Remarks: $cleanRemarks',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontStyle: pw.FontStyle.italic,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ];
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'Approved_Daily_Reports_${DateFormat('yyyyMMdd').format(now)}.pdf',
      );
    } catch (e, stack) {
      print('PDF Export failure: $e\n$stack');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export PDF: $e')),
        );
      }
    }
  }
  // ──────────────────────────────────────────────────────────
  // Weekly Attendance Report PDF
  // ──────────────────────────────────────────────────────────

  static Future<void> generateWeeklyAttendancePdf(
    BuildContext context,
    List<Map<String, dynamic>> historyRecords,
  ) async {
    try {
      final now = DateTime.now();
      final weekStart = now.subtract(const Duration(days: 6));
      final generatedDateStr = DateFormat('MMM dd, yyyy – hh:mm a').format(now);

      // Build list of 7 days (Mon-Sun or today-6 days)
      final List<DateTime> weekDays = List.generate(
        7,
        (i) => DateTime(weekStart.year, weekStart.month, weekStart.day + i),
      );

      // Group records by employee id
      final Map<String, Map<String, dynamic>> byEmployee = {};
      for (final rec in historyRecords) {
        final empObj = rec['employee'] as Map<String, dynamic>?;
        if (empObj == null) continue;
        final empId = empObj['id'] as String? ?? rec['employeeId'] as String? ?? '';
        if (empId.isEmpty) continue;
        byEmployee.putIfAbsent(
          empId,
          () => {
            'firstName': empObj['firstName'] ?? '',
            'lastName': empObj['lastName'] ?? '',
            'records': <Map<String, dynamic>>[],
          },
        );
        (byEmployee[empId]!['records'] as List).add(rec);
      }

      // Helper: determine status label for a given date for an employee
      String dayStatus(List<dynamic> records, DateTime day) {
        for (final r in records) {
          final rawDate = r['attendanceDate'] as String?;
          if (rawDate == null) continue;
          final recDate = DateTime.tryParse(rawDate);
          if (recDate == null) continue;
          if (recDate.year == day.year &&
              recDate.month == day.month &&
              recDate.day == day.day) {
            final st = (r['attendanceStatus'] as String? ?? 'ABSENT').toUpperCase();
            switch (st) {
              case 'PRESENT':
                return 'P';
              case 'LATE':
                return 'L';
              case 'ABSENT':
                return 'A';
              default:
                return st.substring(0, 1);
            }
          }
        }
        // If the day is a future date, leave blank
        if (day.isAfter(DateTime(now.year, now.month, now.day))) return '-';
        return 'A';
      }

      pw.ImageProvider? logoImage;
      try {
        logoImage = await imageFromAssetBundle('assets/Hutech.jpeg');
      } catch (_) {
        try {
          logoImage = await imageFromAssetBundle('assets/logo.png');
        } catch (_) {}
      }

      final pdf = pw.Document();

      // Header label helper
      pw.Widget hCell(String text) => pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            color: PdfColors.blue900,
            alignment: pw.Alignment.center,
            child: pw.Text(
              text,
              style: pw.TextStyle(
                fontSize: 7,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              textAlign: pw.TextAlign.center,
            ),
          );

      // Status cell helper
      pw.Widget sCell(String status) {
        PdfColor bg;
        PdfColor fg;
        switch (status) {
          case 'P':
            bg = PdfColors.green100;
            fg = PdfColors.green800;
            break;
          case 'L':
            bg = PdfColors.orange100;
            fg = PdfColors.orange800;
            break;
          case 'A':
            bg = PdfColors.red100;
            fg = PdfColors.red800;
            break;
          default:
            bg = PdfColors.grey100;
            fg = PdfColors.grey600;
        }
        return pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          color: bg,
          alignment: pw.Alignment.center,
          child: pw.Text(
            status,
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: fg),
          ),
        );
      }

      // Score cell helper
      pw.Widget scoreCell(double pct) {
        PdfColor fg;
        if (pct >= 80) {
          fg = PdfColors.green800;
        } else if (pct >= 50) {
          fg = PdfColors.orange800;
        } else {
          fg = PdfColors.red800;
        }
        return pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          alignment: pw.Alignment.center,
          child: pw.Text(
            '${pct.toStringAsFixed(1)}%',
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: fg),
          ),
        );
      }

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          header: (pw.Context ctx) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  if (logoImage != null)
                    pw.Container(
                      height: 50,
                      child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                    )
                  else
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'HUTECH SOLUTIONS',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
                          ),
                        ),
                        pw.Text(
                          'Track_me Workforce Management',
                          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.blue100,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Text(
                      'WEEKLY ATTENDANCE REPORT',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Divider(thickness: 1, color: PdfColors.grey300),
              pw.SizedBox(height: 10),
            ],
          ),
          footer: (pw.Context ctx) => pw.Column(
            children: [
              pw.Divider(thickness: 0.5, color: PdfColors.grey300),
              pw.SizedBox(height: 4),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Confidential – Internal Administrative Use Only | Hutech Solutions',
                    style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                  ),
                  pw.Text(
                    'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                    style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                  ),
                ],
              ),
            ],
          ),
          build: (pw.Context ctx) {
            final weekRangeStr =
                '${DateFormat('MMM dd').format(weekStart)} – ${DateFormat('MMM dd, yyyy').format(now)}';

            // Build table rows
            final tableRows = <pw.TableRow>[];

            // Header row
            tableRows.add(
              pw.TableRow(
                children: [
                  hCell('#'),
                  hCell('Employee Name'),
                  ...weekDays.map((d) => hCell(DateFormat('EEE\ndd').format(d))),
                  hCell('Score'),
                ],
              ),
            );

            int rowIdx = 1;
            for (final entry in byEmployee.entries) {
              final data = entry.value;
              final records = data['records'] as List<dynamic>;
              final fullName =
                  _sanitizeText('${data['firstName']} ${data['lastName']}'.trim());

              final statuses = weekDays.map((d) => dayStatus(records, d)).toList();

              // Count present + late as "attended"
              final attendedDays = statuses.where((s) => s == 'P' || s == 'L').length;
              final totalWorkingDays = statuses.where((s) => s != '-').length;
              final pct = totalWorkingDays == 0
                  ? 0.0
                  : (attendedDays / totalWorkingDays) * 100.0;

              final isEven = rowIdx % 2 == 0;
              final rowBg = isEven ? PdfColors.grey50 : PdfColors.white;

              tableRows.add(
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: rowBg),
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(vertical: 6),
                      alignment: pw.Alignment.center,
                      child: pw.Text(
                        '$rowIdx',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: pw.Text(
                        fullName,
                        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    ...statuses.map(sCell),
                    scoreCell(pct),
                  ],
                ),
              );
              rowIdx++;
            }

            // Column widths: #, Name, 7 days, Score
            final colWidths = [
              pw.FixedColumnWidth(22),
              pw.FlexColumnWidth(3),
              ...List.filled(7, pw.FlexColumnWidth(1)),
              pw.FixedColumnWidth(40),
            ];

            return [
              // Summary banner
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.blue200),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'WEEKLY ATTENDANCE SUMMARY',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Period: $weekRangeStr   |   Generated: $generatedDateStr',
                          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                    pw.Text(
                      'Total Employees: ${byEmployee.length}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // Legend
              pw.Row(
                children: [
                  pw.Container(width: 14, height: 10, color: PdfColors.green100,
                      child: pw.Center(child: pw.Text('P', style: pw.TextStyle(fontSize: 6, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)))),
                  pw.SizedBox(width: 4),
                  pw.Text('Present  ', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                  pw.Container(width: 14, height: 10, color: PdfColors.orange100,
                      child: pw.Center(child: pw.Text('L', style: pw.TextStyle(fontSize: 6, fontWeight: pw.FontWeight.bold, color: PdfColors.orange800)))),
                  pw.SizedBox(width: 4),
                  pw.Text('Late  ', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                  pw.Container(width: 14, height: 10, color: PdfColors.red100,
                      child: pw.Center(child: pw.Text('A', style: pw.TextStyle(fontSize: 6, fontWeight: pw.FontWeight.bold, color: PdfColors.red800)))),
                  pw.SizedBox(width: 4),
                  pw.Text('Absent  ', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                  pw.Container(width: 14, height: 10, color: PdfColors.grey100,
                      child: pw.Center(child: pw.Text('-', style: pw.TextStyle(fontSize: 6, color: PdfColors.grey600)))),
                  pw.SizedBox(width: 4),
                  pw.Text('Future day', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700)),
                ],
              ),
              pw.SizedBox(height: 10),

              if (byEmployee.isEmpty)
                pw.Center(
                  child: pw.Text(
                    'No attendance records found for this week.',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                  ),
                )
              else
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                  columnWidths: Map.fromEntries(
                    colWidths.asMap().entries.map((e) => MapEntry(e.key, e.value)),
                  ),
                  children: tableRows,
                ),
            ];
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'Weekly_Attendance_Report_${DateFormat('yyyyMMdd').format(now)}.pdf',
      );
    } catch (e, stack) {
      print('Weekly Attendance PDF Export failure: $e\n$stack');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to export PDF: $e')),
        );
      }
    }
  }
}
