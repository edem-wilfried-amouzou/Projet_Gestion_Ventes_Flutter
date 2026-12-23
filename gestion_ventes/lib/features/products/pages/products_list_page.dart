import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../services/category_service.dart';
import '../services/product_service.dart';
import 'categories_page.dart';
import 'product_code_scanner_page.dart';
import 'product_detail_page.dart';
import 'product_form_page.dart';
import 'stock_page.dart';

class ProductsListPage extends StatefulWidget {
  const ProductsListPage({
    super.key,
    this.lectureSeule = false,
    this.loadProducts,
    this.loadCategories,
  });

  final bool lectureSeule;
  final Future<List<Map<String, dynamic>>> Function()? loadProducts;
  final Future<List<Map<String, dynamic>>> Function()? loadCategories;

  @override
  State<ProductsListPage> createState() => _ProductsListPageState();
}

class _ProductsListPageState extends State<ProductsListPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _searchController = TextEditingController();

  List<Map<String, dynamic>> _produits = [];
  List<Map<String, dynamic>> _categories = [];
  dynamic _categorieFiltre;
  bool _stockFaibleUniquement = false;
  bool _chargement = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _chargerDonnees();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _chargerDonnees() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      final results = await Future.wait([
        widget.loadProducts != null
            ? widget.loadProducts!()
            : ProductService().listerProduits(),
        widget.loadCategories != null
            ? widget.loadCategories!()
            : CategoryService().listerCategories(),
      ]);

      if (!mounted) return;
      setState(() {
        _produits = results[0];
        _categories = results[1];
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = messageErreur(e);
        _chargement = false;
      });
    }
  }

  Future<void> _scannerRecherche() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ProductCodeScannerPage()),
    );
    if (code == null || !mounted) return;
    setState(() {
      _categorieFiltre = null;
      _stockFaibleUniquement = false;
      _searchController.text = code;
    });
  }

  List<Map<String, dynamic>> get _produitsFiltres {
    return ProductService.filtrerProduits(
      _produits,
      _searchController.text,
      categoryId: _categorieFiltre,
      stockFaibleUniquement: _stockFaibleUniquement,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtres = _produitsFiltres;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F8),
      appBar: AppBar(
        title: const Text('Produits'),
        backgroundColor: _couleurPrincipale,
        foregroundColor: Colors.white,
        actions: [
          if (!widget.lectureSeule)
            IconButton(
              icon: const Icon(Icons.warehouse_outlined),
              tooltip: 'Gérer le stock',
              onPressed: () async {
                await Navigator.push<void>(
                  context,
                  MaterialPageRoute(builder: (_) => const StockPage()),
                );
                _chargerDonnees();
              },
            ),
          if (!widget.lectureSeule)
            IconButton(
              icon: const Icon(Icons.category_outlined),
              tooltip: 'Catégories',
              onPressed: () async {
                final modifie = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const CategoriesPage()),
                );
                if (modifie == true) {
                  _chargerDonnees();
                }
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
            onPressed: _chargerDonnees,
          ),
        ],
      ),
      floatingActionButton: widget.lectureSeule
          ? null
          : FloatingActionButton.extended(
              backgroundColor: _couleurPrincipale,
              foregroundColor: Colors.white,
              onPressed: () async {
                final cree = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const ProductFormPage()),
                );
                if (cree == true) {
                  _chargerDonnees();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Nouveau produit'),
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
                    hintText: 'Rechercher par nom, code ou catégorie...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? IconButton(
                            icon: const Icon(Icons.qr_code_scanner),
                            tooltip: 'Rechercher par scan',
                            onPressed: _scannerRecherche,
                          )
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          ),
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
                      FilterChip(
                        label: const Text('Toutes'),
                        selected:
                            _categorieFiltre == null && !_stockFaibleUniquement,
                        onSelected: (_) {
                          setState(() {
                            _categorieFiltre = null;
                            _stockFaibleUniquement = false;
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Stock faible'),
                        selected: _stockFaibleUniquement,
                        onSelected: (selected) {
                          setState(() => _stockFaibleUniquement = selected);
                        },
                      ),
                      const SizedBox(width: 8),
                      for (final cat in _categories) ...[
                        FilterChip(
                          label: Text(cat['nom'] as String? ?? ''),
                          selected: _categorieFiltre == cat['id'],
                          onSelected: (selected) {
                            setState(() {
                              _categorieFiltre = selected ? cat['id'] : null;
                            });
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
            child: _chargement
                ? const Center(
                    child: CircularProgressIndicator(color: _couleurPrincipale),
                  )
                : _erreur != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_erreur!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _chargerDonnees,
                                child: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filtres.isEmpty
                        ? const Center(
                            child: Text(
                              'Aucun produit trouvé.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _chargerDonnees,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                              itemCount: filtres.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final p = filtres[index];
                                final nom = p['nom'] as String? ?? '';
                                final code = p['code'] as String? ?? '';
                                final prix = p['prix_vente'] ?? 0;
                                final stock = (p['stock'] as num?)?.toInt() ?? 0;
                                final seuil =
                                    (p['seuil_alerte'] as num?)?.toInt() ?? 0;
                                final stockFaible = stock <= seuil;
                                final actif = p['actif'] == true;
                                final categorie = (p['categories'] is Map)
                                    ? (p['categories']['nom'] as String? ?? '')
                                    : '';

                                return Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: _couleurPrincipale
                                          .withValues(alpha: 0.12),
                                      child: const Icon(
                                        Icons.inventory_2_outlined,
                                        color: _couleurPrincipale,
                                      ),
                                    ),
                                    title: Text(
                                      nom,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$code${categorie.isNotEmpty ? ' • $categorie' : ''}',
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          children: [
                                            Text(
                                              formatFcfa(prix),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: _couleurPrincipale,
                                              ),
                                            ),
                                            Text(
                                              '• Stock: $stock',
                                              style: TextStyle(
                                                color: stockFaible
                                                    ? Colors.red
                                                    : Colors.grey.shade700,
                                                fontWeight: stockFaible
                                                    ? FontWeight.w600
                                                    : FontWeight.normal,
                                              ),
                                            ),
                                            if (!actif)
                                              const Text(
                                                '• Inactif',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () async {
                                      final modifie = await Navigator.push<bool>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ProductDetailPage(
                                            produit: p,
                                            lectureSeule: widget.lectureSeule,
                                          ),
                                        ),
                                      );
                                      if (modifie == true) {
                                        _chargerDonnees();
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}