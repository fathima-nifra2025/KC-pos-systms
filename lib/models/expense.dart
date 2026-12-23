class Expense {
  final String id;
  final String category;
  final String? description;
  final double amount;
  final String date;
  final String? referenceNumber;
  final String? notes;
  final String createdAt;

  Expense({
    required this.id,
    required this.category,
    this.description,
    required this.amount,
    required this.date,
    this.referenceNumber,
    this.notes,
    required this.createdAt,
  });

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      category: map['category'] as String,
      description: map['description'] as String?,
      amount: (map['amount'] as num).toDouble(),
      date: map['date'] as String,
      referenceNumber: map['referenceNumber'] as String?,
      notes: map['notes'] as String?,
      createdAt: map['createdAt'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category': category,
      'description': description,
      'amount': amount,
      'date': date,
      'referenceNumber': referenceNumber,
      'notes': notes,
      'createdAt': createdAt,
    };
  }

  Expense copyWith({
    String? id,
    String? category,
    String? description,
    double? amount,
    String? date,
    String? referenceNumber,
    String? notes,
    String? createdAt,
  }) {
    return Expense(
      id: id ?? this.id,
      category: category ?? this.category,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
