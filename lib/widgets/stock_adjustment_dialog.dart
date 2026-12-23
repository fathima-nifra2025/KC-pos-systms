import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/product.dart';
import '../models/product_variant.dart';
import '../theme/app_theme.dart';
import '../widgets/product_image.dart';

class StockAdjustmentDialog extends StatefulWidget {
  final Product product;
  final ProductVariant? variant;
  final Future<bool> Function({
    required String productId,
    String? variantId,
    required String adjustmentType,
    required int amount,
    String? reason,
  }) onSave;

  const StockAdjustmentDialog({
    super.key,
    required this.product,
    this.variant,
    required this.onSave,
  });

  @override
  State<StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<StockAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  String _adjustmentType = 'add';
  final _amountController = TextEditingController(text: '1');
  final _reasonController = TextEditingController();
  bool _isSaving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  int get _currentStock => widget.variant?.stockQuantity ?? widget.product.stockQuantity;

  int get _parsedAmount => int.tryParse(_amountController.text.trim()) ?? 0;

  int get _predictedStock {
    final amt = _parsedAmount;
    if (_adjustmentType == 'add') return _currentStock + amt;
    if (_adjustmentType == 'remove') return _currentStock - amt;
    if (_adjustmentType == 'set') return amt;
    return _currentStock;
  }

  void _handleSave() async {
    setState(() => _errorMsg = null);
    if (!_formKey.currentState!.validate()) return;

    if (_predictedStock < 0) {
      setState(() => _errorMsg = 'Stock quantity cannot be less than zero');
      return;
    }

    setState(() => _isSaving = true);

    final navigator = Navigator.of(context);
    final success = await widget.onSave(
      productId: widget.product.id,
      variantId: widget.variant?.id,
      adjustmentType: _adjustmentType,
      amount: _parsedAmount,
      reason: _reasonController.text.trim(),
    );

    if (mounted) {
      if (success) {
        navigator.pop(true);
      } else {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final variant = widget.variant;
    final predicted = _predictedStock;

    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(26.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
                        child: const Icon(Icons.edit_note, color: AppColors.primaryBright, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Text('Adjust Product Stock', style: AppTheme.titleStyle(size: 18)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Product Info Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: AppTheme.cardDecoration(color: AppColors.canvas, radius: 10, elevated: false),
                child: Row(
                  children: [
                    ProductImageWidget(
                      imagePath: product.imagePath,
                      category: product.category,
                      width: 44,
                      height: 44,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.titleStyle(size: 14),
                          ),
                          Text(
                            variant != null
                                ? '${product.category} • Size ${variant.size} • ${variant.color}'
                                : '${product.category} • ${product.size ?? '-'} / ${product.color ?? '-'}',
                            style: AppTheme.subtitleStyle(size: 12),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('CURRENT', style: GoogleFonts.inter(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w700)),
                        Text('$_currentStock', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.success)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              if (_errorMsg != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.errorBorder),
                  ),
                  child: Text(_errorMsg!, style: GoogleFonts.inter(color: AppColors.error, fontSize: 13)),
                ),
                const SizedBox(height: 14),
              ],

              Text('Adjustment Type', style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildTypeChoice('add', 'Add Stock (+)'),
                  const SizedBox(width: 8),
                  _buildTypeChoice('remove', 'Remove (-)'),
                  const SizedBox(width: 8),
                  _buildTypeChoice('set', 'Set Exact (=)'),
                ],
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: AppTheme.inputDecoration(
                  label: _adjustmentType == 'set' ? 'New Total Quantity *' : 'Quantity Amount *',
                  hint: 'Enter quantity',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Quantity is required';
                  final parsed = int.tryParse(val.trim());
                  if (parsed == null || parsed < 0) return 'Enter a valid non-negative integer';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _reasonController,
                decoration: AppTheme.inputDecoration(
                  label: 'Reason / Note',
                  hint: 'e.g. Supplier restock, Damaged item, Physical count',
                ),
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: predicted < 0 ? AppColors.errorSoft : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: predicted < 0 ? AppColors.errorBorder : AppColors.primaryBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Resulting Stock Level:', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(
                      '$_currentStock → $predicted',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: predicted < 0 ? AppColors.error : AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _handleSave,
                    style: AppTheme.primaryButtonStyle(),
                    child: _isSaving
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Save Adjustment'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeChoice(String type, String label) {
    final isSelected = _adjustmentType == type;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _adjustmentType = type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primarySoft : AppColors.canvas,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primaryBright : AppColors.border,
              width: isSelected ? 1.8 : 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
