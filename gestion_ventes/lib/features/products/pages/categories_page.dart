import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../services/category_service.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({
    super.key,
    this.loadCategories,
  });

  final Future<List<Map<String, dynamic>>> Function()? loadCategories;

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _service = CategoryService();
  List<Map<String, dynamic>> _categories = [];
  bool _chargement = true;
  String? _erreur;
  bool _modifie = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      final liste = widget.loadCategories != null
          ? await widget.loadCategories!()
          : await _service.listerCategories();
      if (!mounted) return;
      setState(() {
        _categories = liste;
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

  Future<void> _ouvrirFormulaire({Map<String, dynamic>? categorie}) async {
    final controller = TextEditingController(
      text: categorie?['nom'] as String? ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final valide = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          categorie == null ? 'Nouvelle catégorie' : 'Modifier la catégorie',
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nom de la catégorie *',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Le nom est obligatoire.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );

    if (valide != true || !mounted) return;

    try {
      if (categorie == null) {
        await _service.creerCategorie(nom: controller.text);
      } else {
        await _service.modifierCategorie(
          id: categorie['id'],
          nom: controller.text,
        );
      }
      _modifie = true;
      await _charger();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            categorie == null
                ? 'Catégorie ajoutée.'
                : 'Catégorie mise à jour.',
          ),
          backgroundColor: _couleurPrincipale,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messageErreur(e)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_modifie);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F8),
        appBar: AppBar(
          title: const Text('Catégories'),
          backgroundColor: _couleurPrincipale,
          foregroundColor: Colors.white,
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: _couleurPrincipale,
          foregroundColor: Colors.white,
          onPressed: () => _ouvrirFormulaire(),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter'),
        ),
        body: _chargement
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
                            onPressed: _charger,
                            child: const Text('Réessayer'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _categories.isEmpty
                    ? const Center(
                        child: Text(
                          'Aucune catégorie enregistrée.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                        itemCount: _categories.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final cat = _categories[index];
                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              leading: const Icon(
                                Icons.category_outlined,
                                color: _couleurPrincipale,
                              ),
                              title: Text(
                                cat['nom'] as String? ?? '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () =>
                                    _ouvrirFormulaire(categorie: cat),
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}