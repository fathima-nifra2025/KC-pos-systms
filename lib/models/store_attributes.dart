class FashionSize {
  final String id;
  final String name;
  final int sortOrder;
  final bool isActive;
  final String createdAt;

  const FashionSize({
    required this.id,
    required this.name,
    this.sortOrder = 0,
    this.isActive = true,
    required this.createdAt,
  });

  factory FashionSize.fromMap(Map<String, dynamic> map) {
    return FashionSize(
      id: map['id'] as String,
      name: map['name'] as String,
      sortOrder: (map['sortOrder'] as num? ?? 0).toInt(),
      isActive: map['isActive'] == null || map['isActive'] == 1 || map['isActive'] == true,
      createdAt: map['createdAt'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'sortOrder': sortOrder,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt,
    };
  }
}

class FashionColor {
  final String id;
  final String name;
  final String hexCode;
  final bool isActive;
  final String createdAt;

  const FashionColor({
    required this.id,
    required this.name,
    required this.hexCode,
    this.isActive = true,
    required this.createdAt,
  });

  factory FashionColor.fromMap(Map<String, dynamic> map) {
    return FashionColor(
      id: map['id'] as String,
      name: map['name'] as String,
      hexCode: map['hexCode'] as String? ?? '#1E293B',
      isActive: map['isActive'] == null || map['isActive'] == 1 || map['isActive'] == true,
      createdAt: map['createdAt'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'hexCode': hexCode,
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt,
    };
  }
}

class FashionDefaults {
  static const List<String> standardSizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
  static const List<String> departments = ['Men', 'Women', 'Kids', 'Unisex'];

  static const List<Map<String, String>> defaultColors = [
    {'id': 'clr_black', 'name': 'Black', 'hexCode': '#111827'},
    {'id': 'clr_white', 'name': 'White', 'hexCode': '#F8FAFC'},
    {'id': 'clr_navy', 'name': 'Navy Blue', 'hexCode': '#1E3A8A'},
    {'id': 'clr_maroon', 'name': 'Maroon', 'hexCode': '#7F1D1D'},
    {'id': 'clr_emerald', 'name': 'Emerald Green', 'hexCode': '#065F46'},
    {'id': 'clr_rose', 'name': 'Dusty Rose', 'hexCode': '#D4A5A5'},
    {'id': 'clr_beige', 'name': 'Beige', 'hexCode': '#D6C7B2'},
    {'id': 'clr_indigo', 'name': 'Indigo Denim', 'hexCode': '#312E81'},
    {'id': 'clr_charcoal', 'name': 'Charcoal', 'hexCode': '#374151'},
    {'id': 'clr_skyblue', 'name': 'Sky Blue', 'hexCode': '#38BDF8'},
    {'id': 'clr_olive', 'name': 'Olive', 'hexCode': '#4D7C0F'},
    {'id': 'clr_peach', 'name': 'Peach', 'hexCode': '#FDBA74'},
  ];

  static String resolveColorHex(String? colorName, {String fallback = '#64748B'}) {
    if (colorName == null || colorName.trim().isEmpty) return fallback;
    final lower = colorName.trim().toLowerCase();
    for (final c in defaultColors) {
      if (c['name']!.toLowerCase() == lower) return c['hexCode']!;
    }
    if (lower.contains('black')) return '#111827';
    if (lower.contains('white') || lower.contains('cream') || lower.contains('ivory')) return '#F1F5F9';
    if (lower.contains('navy')) return '#1E3A8A';
    if (lower.contains('blue') || lower.contains('indigo') || lower.contains('denim')) return '#2563EB';
    if (lower.contains('red') || lower.contains('maroon') || lower.contains('burgundy')) return '#991B1B';
    if (lower.contains('green') || lower.contains('emerald') || lower.contains('olive')) return '#047857';
    if (lower.contains('pink') || lower.contains('rose') || lower.contains('blush')) return '#E11D48';
    if (lower.contains('beige') || lower.contains('khaki') || lower.contains('tan')) return '#D6C7B2';
    if (lower.contains('peach') || lower.contains('coral') || lower.contains('orange')) return '#F97316';
    if (lower.contains('grey') || lower.contains('gray') || lower.contains('charcoal')) return '#4B5563';
    if (lower.contains('yellow') || lower.contains('gold')) return '#D97706';
    if (lower.contains('purple') || lower.contains('lavender')) return '#7C3AED';
    return fallback;
  }
}

