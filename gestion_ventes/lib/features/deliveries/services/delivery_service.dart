import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/delivery.dart';
import '../models/delivery_event.dart';

class DeliveryService {
  DeliveryService({SupabaseClient? client}) : _client = client;

  static const String bucketPreuvesLivraison = 'preuves_livraison';

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  String? get utilisateurConnecteId => _supabase.auth.currentUser?.id;

  /// Récupère uniquement les livraisons affectées au livreur connecté.
  Future<List<Delivery>> listerMesLivraisons() async {
    final userId = utilisateurConnecteId;
    if (userId == null) {
      throw Exception('Aucun utilisateur connecté.');
    }

    final response = await _supabase
        .from('deliveries')
        .select(
          'id, sale_id, adresse, driver_id, frais, statut, code_qr_remise, '
          'montant_encaisse, date_creation, date_livraison, '
          'sales(numero, total, customers(nom, telephone))',
        )
        .eq('driver_id', userId)
        .order('date_creation', ascending: false);

    return List<Map<String, dynamic>>.from(response)
        .map(Delivery.fromMap)
        .toList();
  }

  /// Récupère l'historique des événements d'une livraison autorisée.
  Future<List<DeliveryEvent>> listerEvenements(String deliveryId) async {
    final response = await _supabase
        .from('delivery_events')
        .select('id, delivery_id, ancien_statut, nouveau_statut, author_id, date')
        .eq('delivery_id', deliveryId)
        .order('date', ascending: false);

    return List<Map<String, dynamic>>.from(response)
        .map(DeliveryEvent.fromMap)
        .toList();
  }

  /// Met à jour le statut d'une livraison et enregistre l'événement associé.
  Future<void> mettreAJourStatut({
    required Delivery delivery,
    required String nouveauStatut,
    String? motif,
    double? montantEncaisse,
  }) async {
    final userId = utilisateurConnecteId;
    if (userId == null) {
      throw Exception('Aucun utilisateur connecté.');
    }
    if (delivery.driverId != userId) {
      throw StateError('Vous ne pouvez pas modifier la livraison d’un autre livreur.');
    }

    final updateData = <String, dynamic>{
      'statut': nouveauStatut,
    };
    if (nouveauStatut == Delivery.statutLivree) {
      updateData['date_livraison'] = DateTime.now().toIso8601String();
      if (montantEncaisse != null) {
        updateData['montant_encaisse'] = montantEncaisse;
      }
    }

    await _supabase
        .from('deliveries')
        .update(updateData)
        .eq('id', delivery.id)
        .eq('driver_id', userId);

    final motifNettoye = motif?.trim();
    final libelleEvent = (nouveauStatut == Delivery.statutEchouee &&
            motifNettoye != null &&
            motifNettoye.isNotEmpty)
        ? 'echouee : $motifNettoye'
        : nouveauStatut;

    await _supabase.from('delivery_events').insert({
      'delivery_id': delivery.id,
      'ancien_statut': delivery.statut,
      'nouveau_statut': libelleEvent,
      'author_id': userId,
    });
  }

  /// Téléverse une preuve de livraison dans le dossier `<deliveryId>/`.
  Future<String> televerserPreuveLivraison({
    required String deliveryId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final ext = extension.toLowerCase().replaceAll('.', '');
    if (!const {'jpg', 'jpeg', 'png', 'webp'}.contains(ext)) {
      throw ArgumentError('Format d’image non supporté ($ext).');
    }

    final chemin =
        '$deliveryId/preuve_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final contentType = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    await _supabase.storage.from(bucketPreuvesLivraison).uploadBinary(
          chemin,
          bytes,
          fileOptions: FileOptions(contentType: contentType),
        );

    return chemin;
  }

  /// Liste les URL signées des preuves de livraison pour [deliveryId].
  Future<List<String>> listerPreuvesSignees(String deliveryId) async {
    final fichiers = await _supabase.storage
        .from(bucketPreuvesLivraison)
        .list(path: deliveryId);

    final urls = <String>[];
    for (final fichier in fichiers) {
      if (fichier.name.isEmpty) continue;
      final url = await _supabase.storage
          .from(bucketPreuvesLivraison)
          .createSignedUrl('$deliveryId/${fichier.name}', 3600);
      urls.add(url);
    }
    return urls;
  }
}
