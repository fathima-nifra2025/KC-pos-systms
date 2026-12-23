class ReturnItem {
  final String id;
  final String returnId;
  final String productId;
  final String? variantId;
  final String? productName;
  final String? size;
  final String? color;
  final int quantity;
  final double refundAmount;

  ReturnItem({
    required this.id,
    required this.returnId,
    required this.productId,
    this.variantId,
    this.productName,
    this.size,
    this.color,
    required this.quantity,
    required this.refundAmount,
  });

  factory ReturnItem.fromMap(Map<String, dynamic> map) {
    return ReturnItem(
      id: map['id'] as String,
      returnId: map['returnId'] as String,
      productId: map['productId'] as String,
      variantId: map['variantId'] as String?,
      productName: map['productName'] as String?,
      size: map['size'] as String?,
      color: map['color'] as String?,
      quantity: (map['quantity'] as num).toInt(),
      refundAmount: (map['refundAmount'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'returnId': returnId,
      'productId': productId,
      'variantId': variantId,
      'size': size,
      'color': color,
      'quantity': quantity,
      'refundAmount': refundAmount,
    };
  }
}

class ReturnRecord {
  final String id;
  final String saleId;
  final String invoiceNumber;
  final double totalRefund;
  final String? reason;
  final String returnType; // 'REFUND' or 'EXCHANGE'
  final String? exchangeSaleId;
  final String? exchangeInvoiceNumber;
  final String timestamp;
  final String? cashierId;
  final List<ReturnItem> items;

  ReturnRecord({
    required this.id,
    required this.saleId,
    required this.invoiceNumber,
    required this.totalRefund,
    this.reason,
    this.returnType = 'REFUND',
    this.exchangeSaleId,
    this.exchangeInvoiceNumber,
    required this.timestamp,
    this.cashierId,
    this.items = const [],
  });

  factory ReturnRecord.fromMap(Map<String, dynamic> map, {List<ReturnItem> items = const []}) {
    return ReturnRecord(
      id: map['id'] as String,
      saleId: map['saleId'] as String,
      invoiceNumber: map['invoiceNumber'] as String,
      totalRefund: (map['totalRefund'] as num).toDouble(),
      reason: map['reason'] as String?,
      returnType: map['returnType'] as String? ?? 'REFUND',
      exchangeSaleId: map['exchangeSaleId'] as String?,
      exchangeInvoiceNumber: map['exchangeInvoiceNumber'] as String?,
      timestamp: map['timestamp'] as String,
      cashierId: map['cashierId'] as String?,
      items: items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'saleId': saleId,
      'invoiceNumber': invoiceNumber,
      'totalRefund': totalRefund,
      'reason': reason,
      'returnType': returnType,
      'exchangeSaleId': exchangeSaleId,
      'exchangeInvoiceNumber': exchangeInvoiceNumber,
      'timestamp': timestamp,
      'cashierId': cashierId,
    };
  }
}
