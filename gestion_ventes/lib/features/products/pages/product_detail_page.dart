import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/utils/formatters.dart';
import '../services/product_label_service.dart';
import '../services/product_service.dart';
import 'product_form_page.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({
    super.key,
    required this.produit,
    this.lectureSeule = false,
  });

  final Map<String, dynamic> produit;
  final bool lectureSeule;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _service = ProductService();
  final _labelService = ProductLabelService();
  late Map<String, dynamic> _produit;
  String? _imageUrlSignee;
  bool _chargement = false;
  bool _aModifie = false;

  @override
  void initState() {
    super.initState();
    _produit = Map<String, dynamic>.from(widget.produit);
    _chargerImage();
  }

  Future<void> _chargerImage() async {
    try {
      final url = await _service.obtenirUrlImageSignee(
        _produit['photo'] as String?,
      );
      if (mounted) setState(() => _imageUrlSignee = url);
    } catch (_) {}
  }

  Future<void> _changerImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (image == null) return;

    setState(() => _chargement = true);
    try {
      final bytes = await image.readAsBytes();
      final parts = image.name.split('.');
      final ext = parts.length > 1 ? parts.last : 'jpg';
      final chemin = await _service.televerserImageProduit(
        productId: _produit['id'],
        bytes: bytes,
        extension: ext,
      );
      _produit['photo'] = chemin;
      _aModifie = true;
      await _chargerImage();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Image du produit mise à jour.'),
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
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _desactiver() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Désactiver le produit'),
        content: Text(
          'Désactiver « ${_produit['nom']} » ? Il ne sera plus disponible à la vente, mais son historique sera conservé.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Désactiver'),
          ),
        ],
      ),
    );

    if (confirme != true) return;

    setState(() => _chargement = true);
    try {
      await _service.desactiverProduit(id: _produit['id']);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produit désactivé.'),
          backgroundColor: _couleurPrincipale,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(messageErreur(e)),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _imprimerEtiquette() async {
    setState(() => _chargement = true);
    try {
      final imprimee = await _labelService.imprimerEtiquette(
        code: (_produit['code'] as String).trim(),
        nom: _produit['nom'] as String? ?? 'Produit',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            imprimee ? 'Étiquette envoyée à l’impression.' : 'Impression annulée.',
          ),
          backgroundColor: _couleurPrincipale,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible de préparer l’étiquette.'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final codeProduit = (_produit['code'] as String?)?.trim() ?? '';
    final codeInterne = codeProduit.startsWith('PRD-');
    final categorie = (_produit['categories'] is Map)
        ? (_produit['categories']['nom'] as String? ?? 'Sans catégorie')
        : 'Sans catégorie';
    final stock = (_produit['stock'] as num?)?.toInt() ?? 0;
    final seuil = (_produit['seuil_alerte'] as num?)?.toInt() ?? 0;
    final stockFaible = stock <= seuil;
    final actif = _produit['actif'] == true;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_aModifie);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F8),
        appBar: AppBar(
          title: Text(_produit['nom'] as String? ?? 'Détail produit'),
          backgroundColor: _couleurPrincipale,
          foregroundColor: Colors.white,
          actions: widget.lectureSeule
              ? null
              : [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Modifier',
                    onPressed: _chargement
                        ? null
                        : () async {
                            final modifie = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProductFormPage(produit: _produit),
                              ),
                            );
                            if (modifie == true && context.mounted) {
                              Navigator.of(context).pop(true);
                            }
                          },
                  ),
                  if (actif)
                    IconButton(
                    icon: const Icon(Icons.block_outlined),
                    tooltip: 'Désactiver',
                    onPressed: _chargement ? null : _desactiver,
                    ),
                ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_imageUrlSignee != null)
                      Image.network(
                        _imageUrlSignee!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.broken_image_outlined,
                          size: 72,
                          color: Colors.grey,
                        ),
                      )
                    else
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 72,
                        color: _couleurPrincipale,
                      ),
                    if (!widget.lectureSeule)
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: FloatingActionButton.small(
                          backgroundColor: _couleurPrincipale,
                          foregroundColor: Colors.white,
                          onPressed: _chargement ? null : _changerImage,
                          child: const Icon(Icons.photo_camera_outlined),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _LigneInfo('Code', '${_produit['code'] ?? '-'}'),
                      _LigneInfo('Nom', '${_produit['nom'] ?? '-'}'),
                      _LigneInfo('Catégorie', categorie),
                      _LigneInfo(
                        'Prix de vente',
                        formatFcfa(_produit['prix_vente']),
                      ),
                      if (!widget.lectureSeule)
                        _LigneInfo(
                          'Prix d’achat',
                          formatFcfa(_produit['prix_achat']),
                        ),
                      _LigneInfo(
                        'Stock actuel',
                        '$stock unité(s)',
                        couleurValeur: stockFaible ? Colors.red : Colors.green,
                      ),
                      _LigneInfo('Seuil d’alerte', '$seuil unité(s)'),
                      _LigneInfo(
                        'Statut',
                        actif ? 'Actif' : 'Inactif',
                        couleurValeur: actif ? Colors.green : Colors.red,
                      ),
                    ],
                  ),
                ),
              ),
              if (codeInterne) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Text(
                          'QR code du produit',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'À utiliser comme étiquette si le produit n’a pas de code-barres.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        QrImageView(
                          data: codeProduit,
                          version: QrVersions.auto,
                          size: 200,
                          gapless: false,
                          semanticsLabel:
                              'QR code du produit ${_produit['nom'] ?? ''}',
                        ),
                        SelectableText(
                          codeProduit,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _chargement ? null : _imprimerEtiquette,
                          icon: const Icon(Icons.print_outlined),
                          label: const Text('Imprimer l’étiquette'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LigneInfo extends StatelessWidget {
  const _LigneInfo(
    this.libelle,
    this.valeur, {
    this.couleurValeur,
  });

  final String libelle;
  final String valeur;
  final Color? couleurValeur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(libelle, style: const TextStyle(color: Colors.grey)),
          Text(
            valeur,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: couleurValeur,
            ),
          ),
        ],
      ),
    );
  }
}