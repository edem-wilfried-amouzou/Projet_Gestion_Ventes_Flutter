import 'dart:math';

import 'package:flutter/material.dart';

import '../services/category_service.dart';
import '../services/product_service.dart';
import 'categories_page.dart';
import 'product_code_scanner_page.dart';

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({
    super.key,
    this.produit,
    this.loadCategories,
    this.onSaveProduct,
    this.scanProductCode,
    this.generateInternalCode,
  });

  final Map<String, dynamic>? produit;
  final Future<List<Map<String, dynamic>>> Function()? loadCategories;
  final Future<void> Function(Map<String, dynamic> payload)? onSaveProduct;
  final Future<String?> Function(BuildContext context)? scanProductCode;
  final String Function()? generateInternalCode;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nomController;
  late final TextEditingController _prixVenteController;
  late final TextEditingController _prixAchatController;
  late final TextEditingController _stockController;
  late final TextEditingController _seuilController;

  List<Map<String, dynamic>> _categories = [];
  dynamic _categoryId;
  bool _actif = true;
  bool _chargementCategories = true;
  bool _enregistrement = false;

  bool get _estEdition => widget.produit != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produit;
    _codeController = TextEditingController(text: p?['code'] as String? ?? '');
    _nomController = TextEditingController(text: p?['nom'] as String? ?? '');
    _prixVenteController = TextEditingController(
      text: p?['prix_vente']?.toString() ?? '',
    );
    _prixAchatController = TextEditingController(
      text: p?['prix_achat']?.toString() ?? '0',
    );
    _stockController = TextEditingController(
      text: p?['stock']?.toString() ?? '0',
    );
    _seuilController = TextEditingController(
      text: p?['seuil_alerte']?.toString() ?? '5',
    );
    _categoryId = p?['category_id'];
    _actif = p == null ? true : (p['actif'] == true);
    _chargerCategories();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nomController.dispose();
    _prixVenteController.dispose();
    _prixAchatController.dispose();
    _stockController.dispose();
    _seuilController.dispose();
    super.dispose();
  }

  Future<void> _chargerCategories() async {
    setState(() => _chargementCategories = true);
    try {
      final liste = widget.loadCategories != null
          ? await widget.loadCategories!()
          : await CategoryService().listerCategories();
      if (!mounted) return;
      setState(() {
        _categories = liste;
        if (_categoryId == null && _categories.isNotEmpty) {
          _categoryId = _categories.first['id'];
        }
        _chargementCategories = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _chargementCategories = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible de charger les catégories : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _enregistrer() async {
    if (_enregistrement || !_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner ou créer une catégorie.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _enregistrement = true);
    try {
      final prixVente = num.parse(_prixVenteController.text.replaceAll(',', '.'));
      final prixAchat = num.parse(_prixAchatController.text.replaceAll(',', '.'));
      final stock = int.parse(_stockController.text.trim());
      final seuil = int.parse(_seuilController.text.trim());

      if (widget.onSaveProduct != null) {
        await widget.onSaveProduct!({
          'code': _codeController.text.trim(),
          'nom': _nomController.text.trim(),
          'category_id': _categoryId,
          'prix_vente': prixVente,
          'prix_achat': prixAchat,
          'stock': stock,
          'seuil_alerte': seuil,
          'actif': _actif,
        });
      } else if (_estEdition) {
        await ProductService().modifierProduit(
          id: widget.produit!['id'],
          code: _codeController.text,
          nom: _nomController.text,
          categoryId: _categoryId,
          prixVente: prixVente,
          prixAchat: prixAchat,
          seuilAlerte: seuil,
          actif: _actif,
        );
      } else {
        await ProductService().creerProduit(
          code: _codeController.text,
          nom: _nomController.text,
          categoryId: _categoryId,
          prixVente: prixVente,
          prixAchat: prixAchat,
          stock: stock,
          seuilAlerte: seuil,
          actif: _actif,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _estEdition ? 'Produit mis à jour.' : 'Produit créé avec succès.',
          ),
          backgroundColor: _couleurPrincipale,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur : $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<void> _scannerCode() async {
    final code = widget.scanProductCode != null
        ? await widget.scanProductCode!(context)
        : await Navigator.of(context).push<String>(
            MaterialPageRoute(builder: (_) => const ProductCodeScannerPage()),
          );
    if (code == null || !mounted) return;
    setState(() => _codeController.text = code);
  }

  void _genererCodeInterne() {
    final code = widget.generateInternalCode?.call() ?? _creerCodeInterne();
    setState(() => _codeController.text = code);
  }

  String _creerCodeInterne() {
    final random = Random.secure();
    final partieAleatoire = List.generate(
      12,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join().toUpperCase();
    return 'PRD-$partieAleatoire';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F8),
      appBar: AppBar(
        title: Text(_estEdition ? 'Modifier le produit' : 'Nouveau produit'),
        backgroundColor: _couleurPrincipale,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _codeController,
                      enabled: !_enregistrement,
                      decoration: InputDecoration(
                        labelText: 'Code-barres ou code interne *',
                        prefixIcon: const Icon(Icons.qr_code_2_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Le code produit est obligatoire.'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Scanner le code produit',
                    onPressed: _enregistrement ? null : _scannerCode,
                    icon: const Icon(Icons.document_scanner_outlined),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Générer un code QR interne',
                    onPressed: _enregistrement ? null : _genererCodeInterne,
                    icon: const Icon(Icons.qr_code_2),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nomController,
                enabled: !_enregistrement,
                decoration: InputDecoration(
                  labelText: 'Nom du produit *',
                  prefixIcon: const Icon(Icons.inventory_2_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Le nom du produit est obligatoire.'
                    : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<dynamic>(
                      initialValue: _categories.any((c) => c['id'] == _categoryId)
                          ? _categoryId
                          : null,
                      decoration: InputDecoration(
                        labelText: 'Catégorie *',
                        prefixIcon: const Icon(Icons.category_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _categories
                          .map(
                            (c) => DropdownMenuItem<dynamic>(
                              value: c['id'],
                              child: Text(c['nom'] as String? ?? ''),
                            ),
                          )
                          .toList(),
                      onChanged: (_enregistrement || _chargementCategories)
                          ? null
                          : (val) => setState(() => _categoryId = val),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Gérer les catégories',
                    onPressed: () async {
                      await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CategoriesPage(),
                        ),
                      );
                      _chargerCategories();
                    },
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _prixVenteController,
                      enabled: !_enregistrement,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Prix de vente *',
                        prefixIcon: const Icon(Icons.sell_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) {
                        final val = num.tryParse(
                          (v ?? '').replaceAll(',', '.'),
                        );
                        if (val == null || val <= 0) {
                          return 'Prix > 0 requis.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _prixAchatController,
                      enabled: !_enregistrement,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Prix d’achat *',
                        prefixIcon: const Icon(Icons.shopping_bag_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) {
                        final val = num.tryParse(
                          (v ?? '').replaceAll(',', '.'),
                        );
                        if (val == null || val < 0) {
                          return 'Prix >= 0 requis.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stockController,
                      enabled: !_enregistrement,
                      readOnly: _estEdition,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Stock *',
                        prefixIcon: const Icon(Icons.warehouse_outlined),
                        helperText: _estEdition
                            ? 'Modifiez la quantité depuis l’écran Stock.'
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) {
                        final val = int.tryParse((v ?? '').trim());
                        if (val == null || val < 0) {
                          return 'Stock >= 0 requis.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _seuilController,
                      enabled: !_enregistrement,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Seuil alerte *',
                        prefixIcon: const Icon(Icons.warning_amber_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) {
                        final val = int.tryParse((v ?? '').trim());
                        if (val == null || val < 0) {
                          return 'Seuil >= 0 requis.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Produit actif'),
                subtitle: const Text('Disponible à la vente'),
                value: _actif,
                onChanged: _enregistrement
                    ? null
                    : (v) => setState(() => _actif = v),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _enregistrement ? null : _enregistrer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _couleurPrincipale,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _enregistrement
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          _estEdition
                              ? 'Enregistrer les modifications'
                              : 'Créer le produit',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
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
