import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/features/products/controllers/stock_controller.dart';
import 'package:gestion_ventes/features/products/services/product_service.dart';
import 'package:gestion_ventes/features/products/services/stock_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeProductService extends ProductService {
  _FakeProductService() : super(client: _testClient());
}

class _FakeStockService extends StockService {
  _FakeStockService() : super(client: _testClient());
}

SupabaseClient _testClient() =>
    SupabaseClient('https://example.supabase.co', 'test-key');

void main() {
  test('ne signale que les produits actifs au seuil ou sous le seuil', () {
    final controller = StockController(
      stockService: _FakeStockService(),
      productService: _FakeProductService(),
    )..products = [
      {'id': 1, 'nom': 'Seuil atteint', 'stock': 5, 'seuil_alerte': 5, 'actif': true},
      {'id': 2, 'nom': 'Sous le seuil', 'stock': 2, 'seuil_alerte': 5, 'actif': true},
      {'id': 3, 'nom': 'Stock suffisant', 'stock': 8, 'seuil_alerte': 5, 'actif': true},
      {'id': 4, 'nom': 'Inactif', 'stock': 0, 'seuil_alerte': 5, 'actif': false},
    ];

    expect(
      controller.lowStockProducts.map((product) => product['id']),
      [1, 2],
    );
    controller.dispose();
  });
}