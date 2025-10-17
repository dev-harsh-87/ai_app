import 'dart:io';
import 'package:csv/csv.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import '../../features/expenses/data/models/expense_model.dart';
import '../utils/formatters.dart';

class ExportService {
  /// ✅ Request appropriate permissions based on platform and Android version
  static Future<void> _requestStoragePermission() async {
    if (!Platform.isAndroid) return;

    final sdkInt = int.tryParse(
      (await DeviceInfoPlugin().androidInfo).version.sdkInt.toString(),
    );

    // Android 13+ (Scoped storage, no legacy access)
    if (sdkInt != null && sdkInt >= 33) {
      final mediaPermission = await Permission.photos.request();
      if (!mediaPermission.isGranted) {
        await Permission.manageExternalStorage.request();
      }
    } else {
      final storagePermission = await Permission.storage.request();
      if (!storagePermission.isGranted) {
        await Permission.manageExternalStorage.request();
      }
    }
  }

  /// ✅ Get valid export directory across Android/iOS
  static Future<Directory> _getExportDirectory() async {
    Directory? directory;

    if (Platform.isAndroid) {
      // Try to use public Downloads folder
      final downloads = Directory('/storage/emulated/0/Download');
      if (await downloads.exists()) {
        directory = downloads;
      } else {
        directory = await getExternalStorageDirectory();
      }
    } else {
      // iOS/macOS use app documents
      directory = await getApplicationDocumentsDirectory();
    }

    return directory!;
  }

  /// ✅ Export CSV
  static Future<String> exportToCSV(List<ExpenseModel> expenses) async {
    try {
      await _requestStoragePermission();

      List<List<dynamic>> csvData = [
        ['Date', 'Title', 'Description', 'Amount', 'Category', 'Type']
      ];

      for (var e in expenses) {
        csvData.add([
          AppFormatters.dateShort(e.date),
          e.title,
          e.description,
          e.amount.toStringAsFixed(2),
          e.category,
          e.transactionType,
        ]);
      }

      final csvString = const ListToCsvConverter().convert(csvData);

      final dir = await _getExportDirectory();
      final fileName = 'TransactionReport_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(csvString);

      // Share + optional open
      await Share.shareXFiles([XFile(file.path)],
          text: 'Transaction Report (CSV)', subject: 'Transaction Report');
      await OpenFilex.open(file.path);

      return file.path;
    } catch (e) {
      debugPrint('❌ CSV Export failed: $e');
      throw Exception('Failed to export CSV: $e');
    }
  }

  /// ✅ Export PDF
  static Future<String> exportToPDF(List<ExpenseModel> expenses) async {
    try {
      await _requestStoragePermission();
      final dir = await _getExportDirectory();
      final fileName = 'TransactionReport_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${dir.path}/$fileName');

      final pdf = pw.Document();

      final debitTotal = expenses
          .where((e) => e.transactionType == 'debit')
          .fold(0.0, (sum, e) => sum + e.amount);
      final creditTotal = expenses
          .where((e) => e.transactionType == 'credit')
          .fold(0.0, (sum, e) => sum + e.amount);
      final netTotal = creditTotal - debitTotal;

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (pw.Context context) => [
            pw.Header(
              level: 0,
              child: pw.Text('Transaction Report',
                  style: pw.TextStyle(
                      fontSize: 22, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Text('Generated on: ${AppFormatters.dateShort(DateTime.now())}'),
            pw.SizedBox(height: 16),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Total Transactions: ${expenses.length}'),
                  pw.Text('Credit: ₹${creditTotal.toStringAsFixed(2)}'),
                  pw.Text('Debit: ₹${debitTotal.toStringAsFixed(2)}'),
                  pw.Text(
                    'Net Balance: ₹${netTotal.toStringAsFixed(2)}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Table.fromTextArray(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              headers: ['Date', 'Title', 'Amount', 'Category', 'Type'],
              data: expenses.map((e) {
                return [
                  AppFormatters.dateShort(e.date),
                  e.title,
                  '₹${e.amount.toStringAsFixed(2)}',
                  e.category,
                  e.transactionType,
                ];
              }).toList(),
            ),
          ],
        ),
      );

      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles([XFile(file.path)],
          text: 'Transaction Report (PDF)', subject: 'Transaction Report');
      await OpenFilex.open(file.path);

      return file.path;
    } catch (e) {
      debugPrint('❌ PDF Export failed: $e');
      throw Exception('Failed to export PDF: $e');
    }
  }
}
