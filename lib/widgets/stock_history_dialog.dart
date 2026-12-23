import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../models/stock_movement.dart';
import '../theme/app_theme.dart';

class StockHistoryDialog extends StatelessWidget {
  final Product product;
  final Future<List<StockMovement>> Function(String productId) fetchMovements;

  const StockHistoryDialog({
    super.key,
    required this.product,
    required this.fetchMovements,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
        padding: const EdgeInsets.all(26.0),
        child: Column(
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
                      child: const Icon(Icons.history, color: AppColors.primaryBright, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Stock Movement Audit Trail', style: AppTheme.titleStyle(size: 18)),
                        Text(
                          '${product.name} (${product.availableSizes.join(', ')})',
                          style: AppTheme.subtitleStyle(size: 12),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: FutureBuilder<List<StockMovement>>(
                future: fetchMovements(product.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Failed to load history: ${snapshot.error}', style: const TextStyle(color: AppColors.error)),
                    );
                  }

                  final movements = snapshot.data ?? [];
                  if (movements.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.manage_history, size: 48, color: AppColors.textMuted),
                          const SizedBox(height: 12),
                          Text('No Stock Movements Logged', style: AppTheme.titleStyle(size: 15)),
                          const SizedBox(height: 4),
                          Text('Stock adjustments, sales, and returns will appear here.', style: AppTheme.subtitleStyle(size: 12)),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: movements.length,
                    separatorBuilder: (_, _) => const Divider(color: AppColors.border, height: 1),
                    itemBuilder: (context, index) {
                      final item = movements[index];
                      String formattedTime = item.timestamp;
                      try {
                        formattedTime = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(item.timestamp));
                      } catch (_) {}

                      final isPositive = item.quantity > 0;
                      final typeColor = item.movementType == 'RESTOCK' || item.movementType == 'RETURN'
                          ? AppColors.success
                          : item.movementType == 'SALE'
                              ? AppColors.primaryBright
                              : AppColors.warning;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: typeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.movementType,
                                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: typeColor),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.note ?? 'Stock Adjustment',
                                    style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                  ),
                                  Text(formattedTime, style: GoogleFonts.inter(fontSize: 11, color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            Text(
                              isPositive ? '+${item.quantity}' : '${item.quantity}',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: isPositive ? AppColors.success : AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: AppTheme.primaryButtonStyle(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
