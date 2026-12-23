import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../database/db_helper.dart';
import '../models/sale.dart';
import '../theme/app_theme.dart';

class ReceiptPreviewDialog extends StatefulWidget {
  final Sale sale;
  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String currency;
  final String footerNote;

  const ReceiptPreviewDialog({
    super.key,
    required this.sale,
    this.storeName = 'KC Store',
    this.storeAddress = '123 Fashion Avenue, Colombo, Sri Lanka',
    this.storePhone = '+94 11 234 5678',
    this.currency = 'LKR',
    this.footerNote = 'Thank you for shopping with KC Store! Goods once sold can be exchanged within 7 days with original receipt.',
  });

  @override
  State<ReceiptPreviewDialog> createState() => _ReceiptPreviewDialogState();
}

class _ReceiptPreviewDialogState extends State<ReceiptPreviewDialog> {
  bool _isThermal = true;
  late String _storeName;
  late String _storeAddress;
  late String _storePhone;
  late String _footerNote;

  @override
  void initState() {
    super.initState();
    _storeName = widget.storeName;
    _storeAddress = widget.storeAddress;
    _storePhone = widget.storePhone;
    _footerNote = widget.footerNote;
    _loadStoreMeta();
  }

  Future<void> _loadStoreMeta() async {
    try {
      final settings = await DBHelper().getAllSettings();
      if (!mounted) return;
      setState(() {
        _storeName = settings['storeName'] ?? _storeName;
        _storeAddress = settings['storeAddress'] ?? _storeAddress;
        _storePhone = settings['storePhone'] ?? _storePhone;
        _footerNote = settings['receiptFooter'] ?? _footerNote;
      });
    } catch (_) {}
  }

  Future<pw.Document> _generatePdfDoc() async {
    final pdf = pw.Document();
    final sale = widget.sale;
    final currency = widget.currency;

    final pageFormat = _isThermal ? PdfPageFormat.roll80 : PdfPageFormat.a4;

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  _storeName.toUpperCase(),
                  style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _storeAddress,
                  style: const pw.TextStyle(fontSize: 9),
                  textAlign: pw.TextAlign.center,
                ),
                pw.Text('Tel: $_storePhone', style: const pw.TextStyle(fontSize: 9)),
                pw.Divider(thickness: 0.5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Invoice: ${sale.invoiceNumber}', style: const pw.TextStyle(fontSize: 9)),
                    pw.Text(
                      sale.timestamp.length >= 16 ? sale.timestamp.substring(0, 16) : sale.timestamp,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
                if (sale.cashierName != null)
                  pw.Align(
                    alignment: pw.Alignment.centerLeft,
                    child: pw.Text('Cashier: ${sale.cashierName}', style: const pw.TextStyle(fontSize: 9)),
                  ),
                if (sale.customerName != null)
                  pw.Align(
                    alignment: pw.Alignment.centerLeft,
                    child: pw.Text('Customer: ${sale.customerName}', style: const pw.TextStyle(fontSize: 9)),
                  ),
                pw.Divider(thickness: 0.5),
                pw.Table(
                  columnWidths: {
                    0: const pw.FlexColumnWidth(3),
                    1: const pw.FlexColumnWidth(1),
                    2: const pw.FlexColumnWidth(1.5),
                    3: const pw.FlexColumnWidth(1.5),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.5))),
                      children: [
                        pw.Text('Item', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Qty', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Price', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                        pw.Text('Total', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                      ],
                    ),
                    ...sale.items.map((item) {
                      final variant = [item.size, item.color].where((e) => e != null && e.isNotEmpty).join('/');
                      return pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(vertical: 2),
                            child: pw.Text(
                              '${item.productName}${variant.isNotEmpty ? " ($variant)" : ""}',
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(vertical: 2),
                            child: pw.Text('${item.quantity}', textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 8)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(vertical: 2),
                            child: pw.Text(item.unitPrice.toStringAsFixed(2), textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 8)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(vertical: 2),
                            child: pw.Text(item.subtotal.toStringAsFixed(2), textAlign: pw.TextAlign.right, style: const pw.TextStyle(fontSize: 8)),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
                pw.Divider(thickness: 0.5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 9)),
                    pw.Text(
                      '$currency ${(sale.totalAmount - sale.taxAmount + sale.discountAmount).toStringAsFixed(2)}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
                if (sale.discountAmount > 0)
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Discount:', style: const pw.TextStyle(fontSize: 9)),
                      pw.Text('-$currency ${sale.discountAmount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                if (sale.taxAmount > 0)
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('Tax:', style: const pw.TextStyle(fontSize: 9)),
                      pw.Text('$currency ${sale.taxAmount.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('GRAND TOTAL:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    pw.Text('$currency ${sale.totalAmount.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                pw.Divider(thickness: 0.5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Payment Method:', style: const pw.TextStyle(fontSize: 8)),
                    pw.Text(sale.paymentMethod, style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Tendered:', style: const pw.TextStyle(fontSize: 8)),
                    pw.Text('$currency ${sale.amountTendered.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Change:', style: const pw.TextStyle(fontSize: 8)),
                    pw.Text('$currency ${sale.changeGiven.toStringAsFixed(2)}', style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Text(_footerNote, textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 7)),
              ],
            ),
          );
        },
      ),
    );

    return pdf;
  }

  Future<String> _writeReceiptPdfFile() async {
    final doc = await _generatePdfDoc();
    final bytes = await doc.save();

    Directory? targetDir;
    try {
      targetDir = await getDownloadsDirectory();
    } catch (_) {}
    targetDir ??= await getApplicationDocumentsDirectory();

    final filePath = '${targetDir.path}${Platform.pathSeparator}Receipt_${widget.sale.invoiceNumber}.pdf';
    await File(filePath).writeAsBytes(bytes);
    return filePath;
  }

  Future<void> _printReceipt() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final filePath = await _writeReceiptPdfFile();
      bool launchedPrint = false;

      if (Platform.isWindows) {
        try {
          final result = await Process.run(
            'powershell',
            ['-NoProfile', '-Command', 'Start-Process -FilePath "$filePath" -Verb Print'],
          );
          if (result.exitCode == 0) {
            launchedPrint = true;
          } else {
            await Process.run('cmd', ['/c', 'start', '', filePath]);
          }
        } catch (_) {}
      }

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              launchedPrint
                  ? 'Sent receipt to Windows printer & saved: $filePath'
                  : 'Receipt saved & opened for printing: $filePath',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Print failed: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _savePdfToDisk() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final filePath = await _writeReceiptPdfFile();
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('PDF saved successfully to:\n$filePath'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed to save PDF: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    final currency = widget.currency;

    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        width: 530,
        height: 730,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.receipt_long, color: AppColors.primaryBright, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Text('Customer Receipt Preview', style: AppTheme.titleStyle(size: 18)),
                  ],
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('80mm')),
                    ButtonSegment(value: false, label: Text('A4')),
                  ],
                  selected: {_isThermal},
                  onSelectionChanged: (val) => setState(() => _isThermal = val.first),
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Paper Receipt Preview
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderStrong),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.sidebar.withValues(alpha: 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        _storeName.toUpperCase(),
                        style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87, letterSpacing: 1),
                      ),
                      Text(
                        _storeAddress,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 11, color: Colors.black54),
                      ),
                      Text(
                        'Tel: $_storePhone',
                        style: GoogleFonts.inter(fontSize: 11, color: Colors.black54),
                      ),
                      const Divider(color: Colors.black26, thickness: 1),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Invoice: ${sale.invoiceNumber}',
                            style: GoogleFonts.inter(fontSize: 11, color: Colors.black87, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            sale.timestamp.length >= 16 ? sale.timestamp.substring(0, 16) : sale.timestamp,
                            style: GoogleFonts.inter(fontSize: 11, color: Colors.black54),
                          ),
                        ],
                      ),
                      if (sale.cashierName != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Cashier: ${sale.cashierName}', style: GoogleFonts.inter(fontSize: 11, color: Colors.black54)),
                        ),
                      if (sale.customerName != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Customer: ${sale.customerName}', style: GoogleFonts.inter(fontSize: 11, color: Colors.black54)),
                        ),
                      const Divider(color: Colors.black26, thickness: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(flex: 3, child: Text('Item', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87))),
                            Expanded(child: Text('Qty', textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87))),
                            Expanded(flex: 2, child: Text('Price', textAlign: TextAlign.right, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87))),
                            Expanded(flex: 2, child: Text('Total', textAlign: TextAlign.right, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black87))),
                          ],
                        ),
                      ),
                      const Divider(color: Colors.black12, thickness: 0.5),
                      ...sale.items.map((item) {
                        final variant = [item.size, item.color].where((e) => e != null && e.isNotEmpty).join(' / ');
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  '${item.productName}${variant.isNotEmpty ? " ($variant)" : ""}',
                                  style: GoogleFonts.inter(fontSize: 11, color: Colors.black87),
                                ),
                              ),
                              Expanded(
                                child: Text('${item.quantity}', textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 11, color: Colors.black87)),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(item.unitPrice.toStringAsFixed(2), textAlign: TextAlign.right, style: GoogleFonts.inter(fontSize: 11, color: Colors.black87)),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(item.subtotal.toStringAsFixed(2), textAlign: TextAlign.right, style: GoogleFonts.inter(fontSize: 11, color: Colors.black87)),
                              ),
                            ],
                          ),
                        );
                      }),
                      const Divider(color: Colors.black26, thickness: 1),
                      _buildReceiptRow('Subtotal', '$currency ${(sale.totalAmount - sale.taxAmount + sale.discountAmount).toStringAsFixed(2)}'),
                      if (sale.discountAmount > 0)
                        _buildReceiptRow('Discount', '-$currency ${sale.discountAmount.toStringAsFixed(2)}', color: AppColors.error),
                      if (sale.taxAmount > 0)
                        _buildReceiptRow('Tax', '$currency ${sale.taxAmount.toStringAsFixed(2)}'),
                      const SizedBox(height: 4),
                      _buildReceiptRow('GRAND TOTAL', '$currency ${sale.totalAmount.toStringAsFixed(2)}', isBold: true, fontSize: 13),
                      const Divider(color: Colors.black26, thickness: 1),
                      _buildReceiptRow('Payment Method', sale.paymentMethod),
                      _buildReceiptRow('Amount Tendered', '$currency ${sale.amountTendered.toStringAsFixed(2)}'),
                      _buildReceiptRow('Change Given', '$currency ${sale.changeGiven.toStringAsFixed(2)}', isBold: true),
                      const SizedBox(height: 12),
                      Text(
                        _footerNote,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(fontSize: 10, color: Colors.black54, fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _savePdfToDisk,
                    icon: const Icon(Icons.download, size: 18),
                    label: const Text('SAVE PDF'),
                    style: AppTheme.outlineButtonStyle(
                      foregroundColor: AppColors.primary,
                      borderColor: AppColors.primaryBorder,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _printReceipt,
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('PRINT RECEIPT'),
                    style: AppTheme.primaryButtonStyle(),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  tooltip: 'Close',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false, double fontSize = 11, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.inter(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: Colors.black87)),
          Text(value, style: GoogleFonts.inter(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color ?? Colors.black87)),
        ],
      ),
    );
  }
}
