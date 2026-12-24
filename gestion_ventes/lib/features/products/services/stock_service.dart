import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/stock_movement.dart';

class StockService {
  StockService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<List<StockMovement>> listerMouvements({int limite = 100}) async {
    final response = await _supabase
        .from('stock_movements')
        .select(
          '*, products!stock_movements_product_id_fkey(nom, code), '
          'profiles!stock_movements_auteur_fkey(nom)',
        )
        .order('date', ascending: false)
        .limit(limite);

    return (response as List)
        .map(
          (row) => StockMovement.fromMap(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  Future<StockMovement> enregistrerMouvement({
    required int productId,
    required String type,
    required int quantite,
    String? motif,
  }) async {
    if (!{'entree', 'ajustement'}.contains(type)) {
      throw ArgumentError('Type de mouvement invalide.');
    }
    if (quantite == 0 || (type == 'entree' && quantite < 0)) {
      throw ArgumentError('La quantité saisie est invalide.');
    }

    final response = await _supabase.rpc(
      'enregistrer_mouvement_stock',
      params: {
        'p_product_id': productId,
        'p_type': type,
        'p_quantite': quantite,
        'p_motif': motif,
      },
    );
    return StockMovement.fromMap(Map<String, dynamic>.from(response as Map));
  }
}