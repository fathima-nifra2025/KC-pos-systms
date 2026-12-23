import 'sale_item.dart';

class Sale {
  final String id;
  final String invoiceNumber;
  final String? customerId;
  final String? customerName;
  final double totalAmount;
  final double taxAmount;
  final double discountAmount;
  final String paymentMethod;
  final double amountTendered;
  final double changeGiven;
  final String timestamp;
  final String? cashierId;
  final String? cashierName;
  final String? notes;
  final List<SaleItem> items;

  Sale({
    required this.id,
    required this.invoiceNumber,
    this.customerId,
    this.customerName,
    required this.totalAmount,
    required this.taxAmount,
    required this.discountAmount,
    required this.paymentMethod,
    required this.amountTendered,
    required this.changeGiven,
    required this.timestamp,
    this.cashierId,
    this.cashierName,
    this.notes,
    this.items = const [],
  });

  factory Sale.fromMap(Map<String, dynamic> map, {List<SaleItem> items = const []}) {
    return Sale(
      id: map['id'] as String,
      invoiceNumber: map['invoiceNumber'] as String,
      customerId: map['customerId'] as String?,
      customerName: map['customerName'] as String?,
      totalAmount: (map['totalAmount'] as num).toDouble(),
      taxAmount: (map['taxAmount'] as num).toDouble(),
      discountAmount: (map['discountAmount'] as num).toDouble(),
      paymentMethod: map['paymentMethod'] as String,
      amountTendered: (map['amountTendered'] as num).toDouble(),
      changeGiven: (map['changeGiven'] as num).toDouble(),
      timestamp: map['timestamp'] as String,
      cashierId: map['cashierId'] as String?,
      cashierName: map['cashierName'] as String?,
      notes: map['notes'] as String?,
      items: items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoiceNumber': invoiceNumber,
      'customerId': customerId,
      'customerName': customerName,
      'totalAmount': totalAmount,
      'taxAmount': taxAmount,
      'discountAmount': discountAmount,
      'paymentMethod': paymentMethod,
      'amountTendered': amountTendered,
      'changeGiven': changeGiven,
      'timestamp': timestamp,
      'cashierId': cashierId,
      'cashierName': cashierName,
      'notes': notes,
    };
  }

  Sale copyWith({
    String? id,
    String? invoiceNumber,
    String? customerId,
    String? customerName,
    double? totalAmount,
    double? taxAmount,
    double? discountAmount,
    String? paymentMethod,
    double? amountTendered,
    double? changeGiven,
    String? timestamp,
    String? cashierId,
    String? cashierName,
    String? notes,
    List<SaleItem>? items,
  }) {
    return Sale(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      totalAmount: totalAmount ?? this.totalAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      amountTendered: amountTendered ?? this.amountTendered,
      changeGiven: changeGiven ?? this.changeGiven,
      timestamp: timestamp ?? this.timestamp,
      cashierId: cashierId ?? this.cashierId,
      cashierName: cashierName ?? this.cashierName,
      notes: notes ?? this.notes,
      items: items ?? this.items,
    );
  }
}
