class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.type,
    required this.quantity,
    required this.stockBefore,
    required this.stockAfter,
    required this.date,
    this.productName,
    this.productCode,
    this.authorName,
    this.reason,
  });

  final int id;
  final int productId;
  final String type;
  final int quantity;
  final int stockBefore;
  final int stockAfter;
  final DateTime date;
  final String? productName;
  final String? productCode;
  final String? authorName;
  final String? reason;

  factory StockMovement.fromMap(Map<String, dynamic> map) {
    final product = map['products'] is Map
        ? Map<String, dynamic>.from(map['products'] as Map)
        : const <String, dynamic>{};
    final author = map['profiles'] is Map
        ? Map<String, dynamic>.from(map['profiles'] as Map)
        : const <String, dynamic>{};

    return StockMovement(
      id: (map['id'] as num).toInt(),
      productId: (map['product_id'] as num).toInt(),
      type: map['type'] as String,
      quantity: (map['quantite'] as num).toInt(),
      stockBefore: (map['stock_avant'] as num).toInt(),
      stockAfter: (map['stock_apres'] as num).toInt(),
      date: DateTime.parse(map['date'] as String),
      productName: product['nom'] as String?,
      productCode: product['code'] as String?,
      authorName: author['nom'] as String?,
      reason: map['motif'] as String?,
    );
  }

  String get typeLabel {
    switch (type) {
      case 'entree':
        return 'Entrée';
      case 'ajustement':
        return 'Ajustement';
      case 'vente':
        return 'Vente';
      case 'annulation':
        return 'Annulation';
      default:
        return type;
    }
  }
}