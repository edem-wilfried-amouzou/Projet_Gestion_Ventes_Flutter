import 'package:flutter/foundation.dart';

import '../models/stock_movement.dart';
import '../services/product_service.dart';
import '../services/stock_service.dart';

class StockController extends ChangeNotifier {
  StockController({
    StockService? stockService,
    ProductService? productService,
  }) : _stockService = stockService ?? StockService(),
       _productService = productService ?? ProductService();

  final StockService _stockService;
  final ProductService _productService;

  List<Map<String, dynamic>> products = [];
  List<StockMovement> movements = [];
  bool loading = false;
  bool saving = false;
  String? error;

  List<Map<String, dynamic>> get lowStockProducts => products.where((product) {
    final current = (product['stock'] as num?)?.toInt() ?? 0;
    final threshold = (product['seuil_alerte'] as num?)?.toInt() ?? 0;
    return product['actif'] == true && current <= threshold;
  }).toList();

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final values = await Future.wait([
        _productService.listerProduits(),
        _stockService.listerMouvements(),
      ]);
      products = values[0] as List<Map<String, dynamic>>;
      movements = values[1] as List<StockMovement>;
    } catch (exception) {
      error = exception.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> registerMovement({
    required int productId,
    required String type,
    required int quantity,
    String? reason,
  }) async {
    saving = true;
    error = null;
    notifyListeners();
    try {
      await _stockService.enregistrerMouvement(
        productId: productId,
        type: type,
        quantite: quantity,
        motif: reason,
      );
      final values = await Future.wait([
        _productService.listerProduits(),
        _stockService.listerMouvements(),
      ]);
      products = values[0] as List<Map<String, dynamic>>;
      movements = values[1] as List<StockMovement>;
    } catch (exception) {
      error = exception.toString();
      rethrow;
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}