import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class ProductService {
  ProductService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  static const String bucketImagesProduits = 'images_produits';

  final SupabaseClient _supabase;

  Future<List<Map<String, dynamic>>> listerProduits() async {
    final response = await _supabase
        .from('products')
        .select('*, categories(id, nom)')
        .order('nom', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  static List<Map<String, dynamic>> filtrerProduits(
    List<Map<String, dynamic>> produits,
    String recherche, {
    dynamic categoryId,
    bool? actifFiltre,
    bool stockFaibleUniquement = false,
  }) {
    final terme = recherche.trim().toLowerCase();

    return produits.where((p) {
      if (categoryId != null && p['category_id'] != categoryId) {
        return false;
      }
      if (actifFiltre != null && (p['actif'] == true) != actifFiltre) {
        return false;
      }
      if (stockFaibleUniquement) {
        final stock = (p['stock'] as num?)?.toInt() ?? 0;
        final seuil = (p['seuil_alerte'] as num?)?.toInt() ?? 0;
        if (stock > seuil) return false;
      }
      if (terme.isEmpty) return true;

      final nom = (p['nom'] as String? ?? '').toLowerCase();
      final code = (p['code'] as String? ?? '').toLowerCase();
      final cat = (p['categories'] is Map)
          ? ((p['categories']['nom'] as String?) ?? '').toLowerCase()
          : '';

      return nom.contains(terme) || code.contains(terme) || cat.contains(terme);
    }).toList();
  }

  Future<Map<String, dynamic>> creerProduit({
    required String code,
    required String nom,
    required dynamic categoryId,
    required num prixVente,
    required num prixAchat,
    required int stock,
    required int seuilAlerte,
    bool actif = true,
  }) async {
    _validerChampsProduit(
      code: code,
      nom: nom,
      prixVente: prixVente,
      prixAchat: prixAchat,
      stock: stock,
      seuilAlerte: seuilAlerte,
    );

    final response = await _supabase
        .from('products')
        .insert({
          'code': code.trim(),
          'nom': nom.trim(),
          'category_id': categoryId,
          'prix_vente': prixVente,
          'prix_achat': prixAchat,
          'stock': stock,
          'seuil_alerte': seuilAlerte,
          'actif': actif,
        })
        .select('*, categories(id, nom)')
        .single();

    return Map<String, dynamic>.from(response);
  }

  Future<void> modifierProduit({
    required dynamic id,
    required String code,
    required String nom,
    required dynamic categoryId,
    required num prixVente,
    required num prixAchat,
    required int stock,
    required int seuilAlerte,
    required bool actif,
  }) async {
    _validerChampsProduit(
      code: code,
      nom: nom,
      prixVente: prixVente,
      prixAchat: prixAchat,
      stock: stock,
      seuilAlerte: seuilAlerte,
    );

    await _supabase
        .from('products')
        .update({
          'code': code.trim(),
          'nom': nom.trim(),
          'category_id': categoryId,
          'prix_vente': prixVente,
          'prix_achat': prixAchat,
          'stock': stock,
          'seuil_alerte': seuilAlerte,
          'actif': actif,
        })
        .eq('id', id);
  }

  Future<void> supprimerProduit({required dynamic id}) async {
    try {
      await _supabase.from('products').delete().eq('id', id);
    } on PostgrestException catch (e) {
      if (e.code == '23503') {
        throw Exception(
          'Ce produit est lié à des ventes ou mouvements de stock. '
          'Désactivez-le plutôt que de le supprimer.',
        );
      }
      rethrow;
    }
  }

  Future<String> televerserImageProduit({
    required dynamic productId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final ext = extension.toLowerCase().replaceAll('.', '');
    final chemin = '$productId/image.$ext';
    final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';

    await _supabase.storage.from(bucketImagesProduits).uploadBinary(
          chemin,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: contentType,
          ),
        );

    await _supabase
        .from('products')
        .update({'photo': chemin})
        .eq('id', productId);

    return chemin;
  }

  Future<String?> obtenirUrlImageSignee(String? photoPath) async {
    if (photoPath == null || photoPath.trim().isEmpty) return null;
    if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
      return photoPath;
    }

    return await _supabase.storage
        .from(bucketImagesProduits)
        .createSignedUrl(photoPath, 3600);
  }

  void _validerChampsProduit({
    required String code,
    required String nom,
    required num prixVente,
    required num prixAchat,
    required int stock,
    required int seuilAlerte,
  }) {
    if (code.trim().isEmpty) {
      throw ArgumentError('Le code produit est obligatoire.');
    }
    if (nom.trim().isEmpty) {
      throw ArgumentError('Le nom du produit est obligatoire.');
    }
    if (prixVente <= 0) {
      throw ArgumentError('Le prix de vente doit être supérieur à 0.');
    }
    if (prixAchat < 0) {
      throw ArgumentError('Le prix d’achat ne peut pas être négatif.');
    }
    if (stock < 0) {
      throw ArgumentError('Le stock ne peut pas être négatif.');
    }
    if (seuilAlerte < 0) {
      throw ArgumentError('Le seuil d’alerte ne peut pas être négatif.');
    }
  }
}
