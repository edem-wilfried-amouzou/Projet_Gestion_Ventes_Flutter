import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/role_guard.dart';
import '../controllers/delivery_controller.dart';
import '../models/delivery.dart';
import '../models/delivery_event.dart';

class DeliveryDetailPage extends StatefulWidget {
  const DeliveryDetailPage({
    super.key,
    required this.delivery,
    required this.controller,
  });

  final Delivery delivery;
  final DeliveryController controller;

  @override
  State<DeliveryDetailPage> createState() => _DeliveryDetailPageState();
}

class _DeliveryDetailPageState extends State<DeliveryDetailPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  late Delivery _delivery;
  List<DeliveryEvent> _evenements = [];
  List<String> _preuvesUrls = [];
  bool _chargementDetails = true;
  bool _actionEnCours = false;

  @override
  void initState() {
    super.initState();
    _delivery = widget.delivery;
    _chargerDetails();
  }

  Future<void> _chargerDetails() async {
    setState(() => _chargementDetails = true);
    try {
      final events = await widget.controller.chargerEvenements(_delivery.id);
      List<String> preuves = [];
      try {
        preuves = await widget.controller.chargerPreuvesSignees(_delivery.id);
      } catch (_) {
        // Le chargement des preuves reste non bloquant.
      }
      if (!mounted) return;
      setState(() {
        _evenements = events;
        _preuvesUrls = preuves;
        _chargementDetails = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _chargementDetails = false);
    }
  }

  Future<void> _changerStatut(String nouveauStatut, {String? motif}) async {
    if (_actionEnCours) return;
    setState(() => _actionEnCours = true);

    try {
      await widget.controller.changerStatut(
        delivery: _delivery,
        nouveauStatut: nouveauStatut,
        motif: motif,
      );

      final maj = widget.controller.livraisons
          .where((d) => d.id == _delivery.id)
          .firstOrNull;
      if (maj != null) {
        _delivery = maj;
      } else {
        _delivery = Delivery(
          id: _delivery.id,
          saleId: _delivery.saleId,
          adresse: _delivery.adresse,
          driverId: _delivery.driverId,
          frais: _delivery.frais,
          statut: nouveauStatut,
          montantEncaisse: _delivery.montantEncaisse,
          dateCreation: _delivery.dateCreation,
          dateLivraison: nouveauStatut == Delivery.statutLivree
              ? DateTime.now()
              : _delivery.dateLivraison,
          codeQrRemise: _delivery.codeQrRemise,
          saleNumero: _delivery.saleNumero,
          saleTotal: _delivery.saleTotal,
          customerName: _delivery.customerName,
          customerPhone: _delivery.customerPhone,
        );
      }

      await _chargerDetails();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Statut mis à jour : ${Delivery.libelleStatut(nouveauStatut)}',
          ),
          backgroundColor: _couleurPrincipale,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _signalerEchec() async {
    final motifController = TextEditingController();
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Signaler un échec'),
        content: TextField(
          controller: motifController,
          decoration: const InputDecoration(
            labelText: 'Motif de l’échec *',
            hintText: 'Ex: Client absent, adresse introuvable...',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (motifController.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    final motif = motifController.text.trim();
    motifController.dispose();

    if (confirme == true && motif.isNotEmpty) {
      await _changerStatut(Delivery.statutEchouee, motif: motif);
    }
  }

  Future<void> _ajouterPreuve() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (image == null) return;

    setState(() => _actionEnCours = true);
    try {
      final bytes = await image.readAsBytes();
      final parts = image.name.split('.');
      final ext = parts.length > 1 ? parts.last : 'jpg';
      await widget.controller.ajouterPreuve(
        deliveryId: _delivery.id,
        bytes: bytes,
        extension: ext,
      );
      await _chargerDetails();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preuve de livraison ajoutée.'),
          backgroundColor: _couleurPrincipale,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur preuve : $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statut = _delivery.statut.toLowerCase();

    return RoleGuard(
      allowedRoles: const [RoleService.livreur],
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F8),
        appBar: AppBar(
          title: Text(
            _delivery.saleNumero != null
                ? 'Livraison ${_delivery.saleNumero}'
                : 'Détail livraison',
          ),
          backgroundColor: _couleurPrincipale,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Statut : ${Delivery.libelleStatut(_delivery.statut)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _couleurPrincipale,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _InfoLigne(
                        icone: Icons.location_on_outlined,
                        label: 'Adresse',
                        valeur: _delivery.adresse,
                      ),
                      if (_delivery.customerName != null)
                        _InfoLigne(
                          icone: Icons.person_outline,
                          label: 'Client',
                          valeur: _delivery.customerName!,
                        ),
                      if (_delivery.customerPhone != null)
                        _InfoLigne(
                          icone: Icons.phone_outlined,
                          label: 'Téléphone',
                          valeur: _delivery.customerPhone!,
                        ),
                      if (_delivery.saleTotal != null)
                        _InfoLigne(
                          icone: Icons.receipt_outlined,
                          label: 'Total commande',
                          valeur: '${_delivery.saleTotal!.toStringAsFixed(0)} FCFA',
                        ),
                      _InfoLigne(
                        icone: Icons.local_shipping_outlined,
                        label: 'Frais de livraison',
                        valeur: '${_delivery.frais.toStringAsFixed(0)} FCFA',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (statut == Delivery.statutEnAttente ||
                  statut == Delivery.statutAffectee) ...[
                FilledButton.icon(
                  onPressed: _actionEnCours
                      ? null
                      : () => _changerStatut(Delivery.statutPriseEnCharge),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: const Text('Prendre en charge'),
                ),
              ] else if (statut == Delivery.statutPriseEnCharge) ...[
                FilledButton.icon(
                  onPressed: _actionEnCours
                      ? null
                      : () => _changerStatut(Delivery.statutEnCours),
                  icon: const Icon(Icons.delivery_dining),
                  label: const Text('Signaler le départ'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _actionEnCours ? null : _signalerEchec,
                  icon: const Icon(Icons.report_problem_outlined, color: Colors.red),
                  label: const Text(
                    'Signaler un échec',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ] else if (statut == Delivery.statutEnCours) ...[
                FilledButton.icon(
                  onPressed: _actionEnCours
                      ? null
                      : () => _changerStatut(Delivery.statutLivree),
                  icon: const Icon(Icons.task_alt),
                  label: const Text('Confirmer la livraison'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _actionEnCours ? null : _signalerEchec,
                  icon: const Icon(Icons.report_problem_outlined, color: Colors.red),
                  label: const Text(
                    'Signaler un échec',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Preuves de livraison',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  TextButton.icon(
                    onPressed: _actionEnCours ? null : _ajouterPreuve,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: const Text('Ajouter'),
                  ),
                ],
              ),
              if (_preuvesUrls.isEmpty)
                const Text(
                  'Aucune preuve ajoutée.',
                  style: TextStyle(color: Colors.grey),
                )
              else
                SizedBox(
                  height: 96,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _preuvesUrls.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        _preuvesUrls[i],
                        width: 96,
                        height: 96,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              const Text(
                'Historique des statuts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (_chargementDetails)
                const Center(child: CircularProgressIndicator())
              else if (_evenements.isEmpty)
                const Text(
                  'Aucun événement enregistré.',
                  style: TextStyle(color: Colors.grey),
                )
              else
                for (final ev in _evenements)
                  Card(
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.history),
                      title: Text(
                        ev.ancienStatut != null
                            ? '${Delivery.libelleStatut(ev.ancienStatut!)} → ${ev.nouveauStatut}'
                            : ev.nouveauStatut,
                      ),
                      subtitle: Text(
                        ev.date.toLocal().toString().substring(0, 16),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoLigne extends StatelessWidget {
  const _InfoLigne({
    required this.icone,
    required this.label,
    required this.valeur,
  });

  final IconData icone;
  final String label;
  final String valeur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 18, color: Colors.grey.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text('$label : $valeur'),
          ),
        ],
      ),
    );
  }
}
