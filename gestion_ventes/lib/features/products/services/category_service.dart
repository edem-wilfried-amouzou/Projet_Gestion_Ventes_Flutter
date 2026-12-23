import 'package:supabase_flutter/supabase_flutter.dart';

class CategoryService {
  CategoryService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  final SupabaseClient _supabase;

  Future<List<Map<String, dynamic>>> listerCategories() async {
    final response = await _supabase
        .from('categories')
        .select('id, nom')
        .order('nom', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  Future<Map<String, dynamic>> creerCategorie({required String nom}) async {
    final nomNettoye = nom.trim();
    if (nomNettoye.isEmpty) {
      throw ArgumentError('Le nom de la catégorie est obligatoire.');
    }

    final response = await _supabase
        .from('categories')
        .insert({'nom': nomNettoye})
        .select('id, nom')
        .single();

    return Map<String, dynamic>.from(response);
  }

  Future<void> modifierCategorie({
    required dynamic id,
    required String nom,
  }) async {
    final nomNettoye = nom.trim();
    if (nomNettoye.isEmpty) {
      throw ArgumentError('Le nom de la catégorie est obligatoire.');
    }

    await _supabase
        .from('categories')
        .update({'nom': nomNettoye})
        .eq('id', id);
  }
}
