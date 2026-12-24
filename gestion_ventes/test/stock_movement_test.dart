import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/features/products/models/stock_movement.dart';

void main() {
  test('parse un mouvement avec ses libellés liés', () {
    final movement = StockMovement.fromMap({
      'id': 7,
      'product_id': 3,
      'type': 'entree',
      'quantite': 12,
      'stock_avant': 5,
      'stock_apres': 17,
      'date': '2026-12-23T10:00:00Z',
      'motif': 'Réception fournisseur',
      'products': {'nom': 'Riz', 'code': 'PRD-001'},
      'profiles': {'nom': 'Gestionnaire'},
    });

    expect(movement.quantity, 12);
    expect(movement.stockAfter, 17);
    expect(movement.typeLabel, 'Entrée');
    expect(movement.productName, 'Riz');
    expect(movement.authorName, 'Gestionnaire');
  });
}