import 'package:flutter/material.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/role_guard.dart';
import '../controllers/delivery_controller.dart';
import '../models/delivery.dart';
import 'delivery_detail_page.dart';

class DeliveriesListPage extends StatefulWidget {
  const DeliveriesListPage({
    super.key,
    this.initialCategory = 'toutes',
    this.controller,
  });

  final String initialCategory;
  final DeliveryController? controller;

  @override
  State<DeliveriesListPage> createState() => _DeliveriesListPageState();
}

class _DeliveriesListPageState extends State<DeliveriesListPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  late final DeliveryController _controller;
  late String _categorie;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _categorie = widget.initialCategory;
    _controller = widget.controller ?? DeliveryController();
    _controller.addListener(_onChanged);
    if (_controller.livraisons.isEmpty && !_controller.chargement) {
      _controller.chargerLivraisons();
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (widget.controller == null) {
      _controller.dispose();
    }
    _searchController.dispose();
    super.dispose();
  }

  List<Delivery> get _livraisonsFiltrees {
    final base = _controller.filtrerParCategorie(_categorie);
    final terme = _searchController.text.trim().toLowerCase();
    if (terme.isEmpty) return base;

    return base.where((d) {
      final adresse = d.adresse.toLowerCase();
      final numero = (d.saleNumero ?? '').toLowerCase();
      final client = (d.customerName ?? '').toLowerCase();
      return adresse.contains(terme) ||
          numero.contains(terme) ||
          client.contains(terme);
    }).toList();
  }

  Color _couleurStatut(Delivery d) {
    if (d.estTerminee) return Colors.green;
    if (d.estEchouee) return Colors.red;
    if (d.estEnCours) return Colors.indigo;
    return Colors.deepOrange;
  }

  @override
  Widget build(BuildContext context) {
    final liste = _livraisonsFiltrees;

    return RoleGuard(
      allowedRoles: const [RoleService.livreur],
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F8),
        appBar: AppBar(
          title: const Text('Mes livraisons'),
          backgroundColor: _couleurPrincipale,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Actualiser',
              onPressed: _controller.chargerLivraisons,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Rechercher par adresse, commande ou client...',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final entry in const [
                          ('toutes', 'Toutes'),
                          ('a_faire', 'À effectuer'),
                          ('en_cours', 'En cours'),
                          ('terminees', 'Terminées'),
                          ('echouees', 'Échouées'),
                        ]) ...[
                          FilterChip(
                            label: Text(entry.$2),
                            selected: _categorie == entry.$1,
                            onSelected: (_) {
                              setState(() => _categorie = entry.$1);
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _controller.chargement
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: _couleurPrincipale,
                      ),
                    )
                  : _controller.erreur != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  size: 48,
                                  color: Colors.red,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _controller.erreur!,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                FilledButton(
                                  onPressed: _controller.chargerLivraisons,
                                  child: const Text('Réessayer'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : liste.isEmpty
                          ? const Center(
                              child: Text(
                                'Aucune livraison dans cette catégorie.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _controller.chargerLivraisons,
                              child: ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: liste.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final d = liste[index];
                                  final couleur = _couleurStatut(d);

                                  return Card(
                                    elevation: 1,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: couleur.withValues(
                                          alpha: 0.15,
                                        ),
                                        child: Icon(
                                          Icons.local_shipping_outlined,
                                          color: couleur,
                                        ),
                                      ),
                                      title: Text(
                                        d.saleNumero != null
                                            ? 'Commande ${d.saleNumero}'
                                            : 'Livraison',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(d.adresse),
                                          if (d.customerName != null)
                                            Text(
                                              'Client : ${d.customerName}'
                                              '${d.customerPhone != null ? ' (${d.customerPhone})' : ''}',
                                            ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: couleur.withValues(
                                                alpha: 0.12,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              Delivery.libelleStatut(d.statut),
                                              style: TextStyle(
                                                color: couleur,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      trailing: const Icon(
                                        Icons.chevron_right_rounded,
                                      ),
                                      onTap: () async {
                                        await Navigator.push<void>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => DeliveryDetailPage(
                                              delivery: d,
                                              controller: _controller,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
