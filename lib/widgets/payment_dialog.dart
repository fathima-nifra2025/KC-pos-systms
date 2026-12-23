import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/pos_provider.dart';
import '../theme/app_theme.dart';

class PaymentDialog extends StatefulWidget {
  final String currency;

  const PaymentDialog({super.key, this.currency = 'LKR'});

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final pos = Provider.of<PosProvider>(context, listen: false);
    _amountController.text = pos.grandTotal.toStringAsFixed(2);
    pos.setAmountTendered(pos.grandTotal);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _setTendered(double amount) {
    final pos = Provider.of<PosProvider>(context, listen: false);
    _amountController.text = amount.toStringAsFixed(2);
    pos.setAmountTendered(amount);
  }

  @override
  Widget build(BuildContext context) {
    final pos = Provider.of<PosProvider>(context);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final currency = widget.currency;

    final isCash = pos.paymentMethod == 'Cash';
    final isValidPayment = !isCash || (pos.amountTendered >= pos.grandTotal);

    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        width: 530,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.successSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.payment, color: AppColors.success, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Text('Payment & Checkout', style: AppTheme.titleStyle(size: 19)),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Total Due Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.sidebar,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      'TOTAL DUE',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF93C5FD),
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$currency ${pos.grandTotal.toStringAsFixed(2)}',
                      style: GoogleFonts.poppins(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (pos.orderDiscount > 0 || pos.taxAmount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Subtotal: $currency ${pos.subtotal.toStringAsFixed(2)}  •  Disc: -$currency ${pos.orderDiscount.toStringAsFixed(2)}  •  Tax: $currency ${pos.taxAmount.toStringAsFixed(2)}',
                          style: GoogleFonts.inter(fontSize: 11, color: AppColors.sidebarMuted),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              Text(
                'Payment Method',
                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _methodBtn(pos, 'Cash', Icons.payments_outlined, AppColors.success),
                  const SizedBox(width: 10),
                  _methodBtn(pos, 'Card', Icons.credit_card_outlined, AppColors.primaryBright),
                  const SizedBox(width: 10),
                  _methodBtn(pos, 'Digital', Icons.qr_code_2_outlined, AppColors.purple),
                ],
              ),
              const SizedBox(height: 16),

              if (isCash) ...[
                Text(
                  'Amount Tendered ($currency)',
                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  onChanged: (val) {
                    final amount = double.tryParse(val) ?? 0.0;
                    pos.setAmountTendered(amount);
                  },
                  decoration: AppTheme.inputDecoration(
                    prefixIcon: const Icon(Icons.payments_outlined, color: AppColors.success),
                    fillColor: AppColors.canvas,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(label: const Text('Exact'), onPressed: () => _setTendered(pos.grandTotal)),
                    ActionChip(label: const Text('1,000'), onPressed: () => _setTendered(1000)),
                    ActionChip(label: const Text('2,000'), onPressed: () => _setTendered(2000)),
                    ActionChip(label: const Text('5,000'), onPressed: () => _setTendered(5000)),
                    ActionChip(label: const Text('10,000'), onPressed: () => _setTendered(10000)),
                  ],
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: pos.amountTendered >= pos.grandTotal ? AppColors.successSoft : AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: pos.amountTendered >= pos.grandTotal ? AppColors.successBorder : AppColors.errorBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Change Given:',
                        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                      ),
                      Text(
                        '$currency ${pos.changeGiven.toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: pos.amountTendered >= pos.grandTotal ? AppColors.success : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        pos.paymentMethod == 'Card' ? Icons.credit_card_outlined : Icons.qr_code_2_outlined,
                        color: AppColors.primaryBright,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pos.paymentMethod == 'Card' ? 'Card Terminal Payment' : 'Digital / QR Payment',
                              style: GoogleFonts.inter(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Confirm $currency ${pos.grandTotal.toStringAsFixed(2)} received via ${pos.paymentMethod.toLowerCase()}.',
                              style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              TextField(
                controller: _notesController,
                decoration: AppTheme.inputDecoration(
                  hint: 'Order notes or tailoring memo (optional)',
                  fillColor: AppColors.canvas,
                ),
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              ),
              const SizedBox(height: 20),

              if (pos.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    pos.errorMessage!,
                    style: const TextStyle(color: AppColors.error, fontSize: 13, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                ),

              ElevatedButton.icon(
                onPressed: (!isValidPayment || pos.isLoading)
                    ? null
                    : () async {
                        final navigator = Navigator.of(context);
                        pos.setNotes(_notesController.text.trim().isEmpty ? null : _notesController.text.trim());
                        final user = auth.currentUser;
                        final cashierId = user?.id ?? 'usr_admin_default';
                        final cashierName = user?.fullName ?? user?.username ?? 'Cashier';

                        final sale = await pos.checkout(
                          cashierId: cashierId,
                          cashierName: cashierName,
                        );

                        if (sale != null && mounted) {
                          navigator.pop(sale);
                        }
                      },
                icon: pos.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle, size: 20),
                label: Text(
                  pos.isLoading ? 'PROCESSING...' : 'COMPLETE TRANSACTION',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700, letterSpacing: 0.8),
                ),
                style: AppTheme.successButtonStyle(padding: const EdgeInsets.symmetric(vertical: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _methodBtn(PosProvider pos, String method, IconData icon, Color accent) {
    final selected = pos.paymentMethod == method;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => pos.setPaymentMethod(method),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.12) : AppColors.canvas,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? accent : AppColors.border,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? accent : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                method,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? accent : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
