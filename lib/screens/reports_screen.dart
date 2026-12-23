import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/reports_provider.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReportsProvider>(context, listen: false).loadAllReports();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _pickCustomDateRange() async {
    final rep = Provider.of<ReportsProvider>(context, listen: false);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: rep.startDate, end: rep.endDate),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF3B82F6),
              surface: Color(0xFF1E293B),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      rep.setDateRange(picked.start, picked.end);
    }
  }

  Future<void> _exportPdfReport() async {
    final rep = Provider.of<ReportsProvider>(context, listen: false);
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final currency = dashboard.currency;

    final pdf = pw.Document();
    final startStr = rep.startDate.toIso8601String().substring(0, 10);
    final endStr = rep.endDate.toIso8601String().substring(0, 10);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('KC Store — Financial & Operational Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                  pw.Text('$startStr to $endStr', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Executive Summary', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Gross Revenue: $currency ${rep.totalRevenue.toStringAsFixed(2)}'),
                pw.Text('Cost of Goods Sold: $currency ${rep.totalCost.toStringAsFixed(2)}'),
                pw.Text('Gross Profit: $currency ${rep.grossProfit.toStringAsFixed(2)}'),
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Operating Expenses: $currency ${rep.totalExpenses.toStringAsFixed(2)}'),
                pw.Text('Net Profit: $currency ${rep.netProfit.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text('Top Selling Garments', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            pw.Table(
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(1),
                2: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  children: [
                    pw.Text('Product', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text('Qty Sold', textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text('Total Revenue', textAlign: pw.TextAlign.right, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  ],
                ),
                ...rep.topSellers.map((s) {
                  return pw.TableRow(
                    children: [
                      pw.Text(s['productName'] as String? ?? 'Item'),
                      pw.Text('${s['totalSold']}', textAlign: pw.TextAlign.center),
                      pw.Text('$currency ${(s['totalRevenue'] as num? ?? 0).toDouble().toStringAsFixed(2)}', textAlign: pw.TextAlign.right),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text('Inventory Valuation', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            pw.Text('Total Inventory Cost Value: $currency ${rep.inventoryCostValue.toStringAsFixed(2)}'),
            pw.Text('Total Inventory Retail Value: $currency ${rep.inventoryRetailValue.toStringAsFixed(2)}'),
            pw.Text('Potential Unrealized Profit: $currency ${rep.inventoryPotentialProfit.toStringAsFixed(2)}'),
          ];
        },
      ),
    );

    try {
      final bytes = await pdf.save();

      Directory? targetDir;
      try { targetDir = await getDownloadsDirectory(); } catch (_) {}
      targetDir ??= await getApplicationDocumentsDirectory();

      final filePath = '${targetDir.path}${Platform.pathSeparator}KC_Store_Report_$startStr-to-$endStr.pdf';
      await File(filePath).writeAsBytes(bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report saved: $filePath'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export PDF failed: $e')));
      }
    }
  }

  Future<void> _exportCsv() async {
    final rep = Provider.of<ReportsProvider>(context, listen: false);
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final currency = dashboard.currency;

    final csvBuffer = StringBuffer();
    csvBuffer.writeln('KC Store — Financial Report');
    csvBuffer.writeln('Period,${rep.startDate.toIso8601String().substring(0, 10)},to,${rep.endDate.toIso8601String().substring(0, 10)}');
    csvBuffer.writeln('');
    csvBuffer.writeln('Metric,Amount ($currency)');
    csvBuffer.writeln('Gross Revenue,${rep.totalRevenue.toStringAsFixed(2)}');
    csvBuffer.writeln('Cost of Goods Sold (COGS),${rep.totalCost.toStringAsFixed(2)}');
    csvBuffer.writeln('Gross Profit,${rep.grossProfit.toStringAsFixed(2)}');
    csvBuffer.writeln('Operating Overheads,${rep.totalExpenses.toStringAsFixed(2)}');
    csvBuffer.writeln('Net Profit,${rep.netProfit.toStringAsFixed(2)}');
    csvBuffer.writeln('Inventory Cost Value,${rep.inventoryCostValue.toStringAsFixed(2)}');
    csvBuffer.writeln('Inventory Retail Value,${rep.inventoryRetailValue.toStringAsFixed(2)}');
    csvBuffer.writeln('');
    csvBuffer.writeln('Top Selling Items');
    csvBuffer.writeln('Product Name,Qty Sold,Total Revenue');
    for (final item in rep.topSellers) {
      csvBuffer.writeln('"${item['productName']}",${item['totalSold']},${item['totalRevenue']}');
    }

    try {
      Directory? targetDir;
      try {
        targetDir = await getDownloadsDirectory();
      } catch (_) {}
      targetDir ??= await getApplicationDocumentsDirectory();

      final now = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${targetDir.path}${Platform.pathSeparator}KC_Store_Report_$now.csv';
      final file = File(filePath);
      await file.writeAsString(csvBuffer.toString());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('CSV Report exported to:\n$filePath'),
            backgroundColor: const Color(0xFF10B981),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export CSV failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rep = Provider.of<ReportsProvider>(context);
    final dashboard = Provider.of<DashboardProvider>(context);
    final currency = dashboard.currency;

    final startStr = rep.startDate.toIso8601String().substring(0, 10);
    final endStr = rep.endDate.toIso8601String().substring(0, 10);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Business Analytics & Reports', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('Period: $startStr to $endStr', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF94A3B8))),
                  ],
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickCustomDateRange,
                      icon: const Icon(Icons.date_range, size: 16),
                      label: const Text('Change Dates'),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Color(0xFF334155))),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _exportCsv,
                      icon: const Icon(Icons.table_chart, size: 16),
                      label: const Text('Export CSV'),
                      style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF10B981), side: const BorderSide(color: Color(0xFF10B981))),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _exportPdfReport,
                      icon: const Icon(Icons.picture_as_pdf, size: 16),
                      label: const Text('Export PDF'),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B82F6), foregroundColor: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Top Quick P&L Metric Cards
            Row(
              children: [
                _buildCard('Gross Revenue', '$currency ${rep.totalRevenue.toStringAsFixed(2)}', const Color(0xFF3B82F6)),
                const SizedBox(width: 12),
                _buildCard('Cost of Goods (COGS)', '$currency ${rep.totalCost.toStringAsFixed(2)}', const Color(0xFF94A3B8)),
                const SizedBox(width: 12),
                _buildCard('Gross Profit', '$currency ${rep.grossProfit.toStringAsFixed(2)}', const Color(0xFF38BDF8)),
                const SizedBox(width: 12),
                _buildCard('Operating Expenses', '$currency ${rep.totalExpenses.toStringAsFixed(2)}', const Color(0xFFEF4444)),
                const SizedBox(width: 12),
                _buildCard('NET PROFIT', '$currency ${rep.netProfit.toStringAsFixed(2)}', rep.netProfit >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444), isHighlight: true),
              ],
            ),
            const SizedBox(height: 18),

            // Tab Bar
            TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: const Color(0xFF38BDF8),
              unselectedLabelColor: const Color(0xFF94A3B8),
              indicatorColor: const Color(0xFF38BDF8),
              tabs: const [
                Tab(text: 'P&L Statement'),
                Tab(text: 'Sales Breakdown'),
                Tab(text: 'Inventory Valuation'),
                Tab(text: 'Top Selling Garments'),
              ],
            ),
            const SizedBox(height: 12),

            // Tab Views
            Expanded(
              child: rep.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        // 1. P&L Statement View
                        _buildPnlView(rep, currency),
                        // 2. Sales Breakdown View
                        _buildSalesBreakdownView(rep, currency),
                        // 3. Inventory Valuation View
                        _buildInventoryValuationView(rep, currency),
                        // 4. Top Selling Garments View
                        _buildTopSellersView(rep, currency),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(String label, String value, Color color, {bool isHighlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isHighlight ? color.withValues(alpha: 0.15) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isHighlight ? color : const Color(0xFF334155)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFF94A3B8))),
            const SizedBox(height: 4),
            Text(value, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildPnlView(ReportsProvider rep, String currency) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: ListView(
        children: [
          Text('Comprehensive Income Statement', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 14),
          _pnlLine('Gross Revenue from Garment Sales', '$currency ${rep.totalRevenue.toStringAsFixed(2)}', false),
          _pnlLine('Discounts Given to Customers', '-$currency ${rep.totalDiscounts.toStringAsFixed(2)}', false, color: Colors.red),
          _pnlLine('Cost of Goods Sold (Wholesale / Fabric Cost)', '-$currency ${rep.totalCost.toStringAsFixed(2)}', false, color: Colors.red),
          const Divider(color: Color(0xFF334155)),
          _pnlLine('GROSS PROFIT', '$currency ${rep.grossProfit.toStringAsFixed(2)}', true, color: const Color(0xFF38BDF8)),
          const Divider(color: Color(0xFF334155)),
          const SizedBox(height: 8),
          Text('Operating Expenses Breakdown', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFFEF4444))),
          const SizedBox(height: 8),
          if (rep.expensesByCategory.isEmpty)
            Text('No expenses recorded for this period', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontStyle: FontStyle.italic)),
          ...rep.expensesByCategory.entries.map((e) {
            return _pnlLine('  • ${e.key}', '$currency ${e.value.toStringAsFixed(2)}', false);
          }),
          _pnlLine('Total Operating Expenses', '-$currency ${rep.totalExpenses.toStringAsFixed(2)}', true, color: const Color(0xFFEF4444)),
          const Divider(color: Color(0xFF334155)),
          const SizedBox(height: 8),
          _pnlLine('NET PROFIT / LOSS', '$currency ${rep.netProfit.toStringAsFixed(2)}', true, fontSize: 18, color: rep.netProfit >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444)),
        ],
      ),
    );
  }

  Widget _pnlLine(String title, String value, bool isBold, {double fontSize = 13, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: GoogleFonts.inter(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: Colors.white70)),
          Text(value, style: GoogleFonts.poppins(fontSize: fontSize, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color ?? Colors.white)),
        ],
      ),
    );
  }

  Widget _buildSalesBreakdownView(ReportsProvider rep, String currency) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: ListView(
        children: [
          Text('Sales Breakdown by Payment Method', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 14),
          ...rep.salesByPaymentMethod.entries.map((e) {
            final percentage = rep.totalRevenue > 0 ? (e.value / rep.totalRevenue) * 100 : 0.0;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(8)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(e.key == 'Cash' ? Icons.payments : Icons.credit_card, color: const Color(0xFF38BDF8)),
                      const SizedBox(width: 10),
                      Text(e.key, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(width: 8),
                      Text('(${percentage.toStringAsFixed(1)}%)', style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12)),
                    ],
                  ),
                  Text('$currency ${e.value.toStringAsFixed(2)}', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF10B981))),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInventoryValuationView(ReportsProvider rep, String currency) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: ListView(
        children: [
          Text('Inventory Stock & Valuation Overview', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 14),
          _pnlLine('Total Clothing Catalog Products', '${rep.totalProducts} items', false),
          _pnlLine('Total Units in Warehouse / Shelves', '${rep.totalUnitsInStock} pieces', false),
          _pnlLine('Inventory Cost Value (Capital Invested)', '$currency ${rep.inventoryCostValue.toStringAsFixed(2)}', true, color: const Color(0xFF38BDF8)),
          _pnlLine('Inventory Retail Value (Potential Revenue)', '$currency ${rep.inventoryRetailValue.toStringAsFixed(2)}', true, color: const Color(0xFF10B981)),
          _pnlLine('Potential Unrealized Gross Profit', '$currency ${rep.inventoryPotentialProfit.toStringAsFixed(2)}', true, color: const Color(0xFFF59E0B)),
          const Divider(color: Color(0xFF334155)),
          const SizedBox(height: 10),
          Text('Items Requiring Restock Alert (${rep.lowStockItems.length})', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFFF59E0B))),
          const SizedBox(height: 8),
          ...rep.lowStockItems.map((p) => ListTile(
                dense: true,
                title: Text(p.name, style: const TextStyle(color: Colors.white)),
                subtitle: Text('Category: ${p.category} | SKU: ${p.sku ?? "—"}', style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11)),
                trailing: Text('${p.stockQuantity} remaining', style: const TextStyle(color: Color(0xFFF59E0B), fontWeight: FontWeight.bold)),
              )),
        ],
      ),
    );
  }

  Widget _buildTopSellersView(ReportsProvider rep, String currency) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: rep.topSellers.isEmpty
          ? Center(child: Text('No sale records found in this range', style: GoogleFonts.inter(color: const Color(0xFF94A3B8))))
          : ListView.separated(
              itemCount: rep.topSellers.length,
              separatorBuilder: (_, __) => const Divider(color: Color(0xFF334155)),
              itemBuilder: (context, index) {
                final item = rep.topSellers[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF2563EB),
                    child: Text('#${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(item['productName'] as String? ?? 'Garment', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text('Total Units Sold: ${item['totalSold']}', style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12)),
                  trailing: Text(
                    '$currency ${(item['totalRevenue'] as num? ?? 0).toDouble().toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(color: const Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                );
              },
            ),
    );
  }
}
