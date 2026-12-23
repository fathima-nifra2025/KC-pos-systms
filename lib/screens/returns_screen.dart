import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../providers/product_provider.dart';
import '../providers/returns_provider.dart';

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({super.key});

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  final TextEditingController _invoiceSearchController = TextEditingController();

  final List<String> _commonReasons = [
    'Size Mismatch / Exchange',
    'Customer Changed Mind',
    'Fabric / Stitching Defect',
    'Color Not as Expected',
    'Incorrect Garment Billed',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReturnsProvider>(context, listen: false).loadReturns();
    });
  }

  @override
  void dispose() {
    _invoiceSearchController.dispose();
    super.dispose();
  }

  void _searchInvoice() async {
    final invoice = _invoiceSearchController.text.trim();
    if (invoice.isEmpty) return;
    await Provider.of<ReturnsProvider>(context, listen: false).searchSaleByInvoice(invoice);
  }

  void _processReturn() async {
    final returnsProvider = Provider.of<ReturnsProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final dashboard = Provider.of<DashboardProvider>(context, listen: false);
    final productProvider = Provider.of<ProductProvider>(context, listen: false);

    final cashierId = auth.currentUser?.id ?? 'usr_admin_default';

    final success = await returnsProvider.processReturn(cashierId: cashierId);

    if (success && mounted) {
      _invoiceSearchController.clear();
      // Refresh inventory and dashboard metrics
      productProvider.loadProducts();
      dashboard.loadDashboardMetrics();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Return processed successfully! Stock restored to inventory.'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final returnsProvider = Provider.of<ReturnsProvider>(context);
    final dashboard = Provider.of<DashboardProvider>(context);
    final currency = dashboard.currency;

    final sale = returnsProvider.searchedSale;
    final draftItems = returnsProvider.draftItems;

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
                    Text('Returns & Exchanges', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 4),
                    Text('Process customer garment returns, refund calculation, and automatic inventory stock restoration', style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF94A3B8))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Top: Search Invoice for Return
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Find Original Invoice', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _invoiceSearchController,
                          onSubmitted: (_) => _searchInvoice(),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Enter Invoice Number (e.g. INV-20260912-0001)...',
                            hintStyle: GoogleFonts.inter(color: const Color(0xFF64748B), fontSize: 13),
                            prefixIcon: const Icon(Icons.search, color: Color(0xFF3B82F6)),
                            filled: true,
                            fillColor: const Color(0xFF0F172A),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF334155))),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF334155))),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: returnsProvider.isLoading ? null : _searchInvoice,
                        icon: const Icon(Icons.search, size: 18),
                        label: const Text('FIND INVOICE'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ],
                  ),
                  if (returnsProvider.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(returnsProvider.errorMessage!, style: const TextStyle(color: Color(0xFFEF4444), fontSize: 13)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Active Return Workspace (If sale found)
            if (sale != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF3B82F6)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.assignment_return, color: Color(0xFF60A5FA), size: 22),
                            const SizedBox(width: 8),
                            Text('Invoice: ${sale.invoiceNumber}', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                            const SizedBox(width: 12),
                            Text('• ${sale.timestamp.substring(0, 16)} • Customer: ${sale.customerName ?? "Walk-in"}', style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12)),
                          ],
                        ),
                        IconButton(
                          onPressed: () => returnsProvider.clearSearch(),
                          icon: const Icon(Icons.close, color: Colors.white70),
                          tooltip: 'Clear',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Items eligible for return
                    Table(
                      columnWidths: const {
                        0: FlexColumnWidth(4),
                        1: FlexColumnWidth(2),
                        2: FlexColumnWidth(2),
                        3: FlexColumnWidth(2),
                        4: FlexColumnWidth(2),
                      },
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(color: Color(0xFF0F172A)),
                          children: [
                            _tableHead('Garment / Product'),
                            _tableHead('Bought Qty'),
                            _tableHead('Unit Price'),
                            _tableHead('Return Qty'),
                            _tableHead('Refund Subtotal'),
                          ],
                        ),
                        ...draftItems.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final draft = entry.value;
                          final item = draft.saleItem;
                          final lineRefund = draft.refundAmount * draft.returnQuantity;

                          return TableRow(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                child: Text('${item.productName}${item.size != null ? " (${item.size})" : ""}', style: GoogleFonts.inter(color: Colors.white)),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                child: Text('${item.quantity}', style: GoogleFonts.inter(color: Colors.white70)),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                child: Text('$currency ${draft.refundAmount.toStringAsFixed(2)}', style: GoogleFonts.inter(color: Colors.white70)),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                                child: Row(
                                  children: [
                                    IconButton(
                                      onPressed: () => returnsProvider.updateDraftItemQuantity(idx, draft.returnQuantity - 1),
                                      icon: const Icon(Icons.remove, size: 14, color: Colors.white70),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(4)),
                                      child: Text('${draft.returnQuantity}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    ),
                                    IconButton(
                                      onPressed: () => returnsProvider.updateDraftItemQuantity(idx, draft.returnQuantity + 1),
                                      icon: const Icon(Icons.add, size: 14, color: Colors.white70),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                child: Text('$currency ${lineRefund.toStringAsFixed(2)}', style: GoogleFonts.poppins(color: const Color(0xFF38BDF8), fontWeight: FontWeight.bold)),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Return controls & reason
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            value: _commonReasons.contains(returnsProvider.reason) ? returnsProvider.reason : _commonReasons.first,
                            dropdownColor: const Color(0xFF1E293B),
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              labelText: 'Return Reason',
                              labelStyle: const TextStyle(color: Color(0xFF94A3B8)),
                              filled: true,
                              fillColor: const Color(0xFF0F172A),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF334155))),
                            ),
                            items: _commonReasons.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                            onChanged: (val) {
                              if (val != null) returnsProvider.setReason(val);
                            },
                          ),
                        ),
                        const SizedBox(width: 20),
                        // Total refund badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF10B981)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('TOTAL REFUND', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF94A3B8))),
                              Text('$currency ${returnsProvider.totalRefundAmount.toStringAsFixed(2)}', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF10B981))),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        // Action button
                        ElevatedButton.icon(
                          onPressed: returnsProvider.totalReturnQuantity > 0 ? _processReturn : null,
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('CONFIRM RETURN & RESTORE STOCK'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF10B981),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Past Returns Audit Log
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF334155)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      decoration: const BoxDecoration(
                        color: Color(0xFF0F172A),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                      ),
                      child: Text('Past Returns Log', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                    Expanded(
                      child: returnsProvider.returns.isEmpty
                          ? Center(
                              child: Text('No past return records', style: GoogleFonts.inter(color: const Color(0xFF94A3B8))),
                            )
                          : ListView.separated(
                              itemCount: returnsProvider.returns.length,
                              separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF334155)),
                              itemBuilder: (context, index) {
                                final ret = returnsProvider.returns[index];
                                return ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFEF4444),
                                    child: Icon(Icons.assignment_return, color: Colors.white, size: 16),
                                  ),
                                  title: Text('Return against ${ret.invoiceNumber}', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                                  subtitle: Text('Reason: ${ret.reason ?? "N/A"} • ${ret.timestamp.substring(0, 16)}', style: GoogleFonts.inter(color: const Color(0xFF94A3B8), fontSize: 12)),
                                  trailing: Text('-$currency ${ret.totalRefund.toStringAsFixed(2)}', style: GoogleFonts.poppins(color: const Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 14)),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tableHead(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Text(text, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 12)),
    );
  }
}
