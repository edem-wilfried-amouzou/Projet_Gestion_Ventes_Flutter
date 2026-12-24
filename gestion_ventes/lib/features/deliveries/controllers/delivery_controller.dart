import 'package:flutter/foundation.dart';

import '../models/delivery.dart';
import '../models/delivery_event.dart';
import '../services/delivery_service.dart';

class DeliveryController extends ChangeNotifier {
  DeliveryController({DeliveryService? service})
      : _service = service ?? DeliveryService();

  final DeliveryService _service;

  List<Delivery> _livraisons = [];
  bool _chargement = false;
  String? _erreur;

  List<Delivery> get livraisons => List.unmodifiable(_livraisons);
  bool get chargement => _chargement;
  String? get erreur => _erreur;

  int get nombreAFaire => _livraisons.where((d) => d.estAFaire).length;
  int get nombreEnCours => _livraisons.where((d) => d.estEnCours).length;
  int get nombreTerminees => _livraisons.where((d) => d.estTerminee).length;
  int get nombreEchouees => _livraisons.where((d) => d.estEchouee).length;

  List<Delivery> filtrerParCategorie(String categorie) {
    return switch (categorie) {
      'a_faire' => _livraisons.where((d) => d.estAFaire).toList(),
      'en_cours' => _livraisons.where((d) => d.estEnCours).toList(),
      'terminees' => _livraisons.where((d) => d.estTerminee).toList(),
      'echouees' => _livraisons.where((d) => d.estEchouee).toList(),
      _ => List<Delivery>.from(_livraisons),
    };
  }

  Future<void> chargerLivraisons() async {
    _chargement = true;
    _erreur = null;
    notifyListeners();

    try {
      _livraisons = await _service.listerMesLivraisons();
    } catch (e) {
      _erreur = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _chargement = false;
      notifyListeners();
    }
  }

  Future<List<DeliveryEvent>> chargerEvenements(String deliveryId) {
    return _service.listerEvenements(deliveryId);
  }

  Future<void> changerStatut({
    required Delivery delivery,
    required String nouveauStatut,
    String? motif,
    double? montantEncaisse,
  }) async {
    await _service.mettreAJourStatut(
      delivery: delivery,
      nouveauStatut: nouveauStatut,
      motif: motif,
      montantEncaisse: montantEncaisse,
    );
    await chargerLivraisons();
  }

  Future<String> ajouterPreuve({
    required String deliveryId,
    required Uint8List bytes,
    required String extension,
  }) {
    return _service.televerserPreuveLivraison(
      deliveryId: deliveryId,
      bytes: bytes,
      extension: extension,
    );
  }

  Future<List<String>> chargerPreuvesSignees(String deliveryId) {
    return _service.listerPreuvesSignees(deliveryId);
  }
}
