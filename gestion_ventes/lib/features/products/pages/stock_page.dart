import 'package:flutter/material.dart';

import '../controllers/stock_controller.dart';
import '../models/stock_movement.dart';
import 'product_code_scanner_page.dart';

class StockPage extends StatefulWidget {
  const StockPage({super.key, this.controller});

  final StockController? controller;

  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  static const _primary = Color(0xFF287C83);

  late final StockController _controller;
  late final bool _ownsController;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? StockController();
    _controller.load();
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _ouvrirMouvement() async {
    final products = _controller.products
        .where((product) => product['actif'] == true)
        .toList();
    if (products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun produit actif à mettre à jour.')),
      );
      return;
    }

    final payload = await showDialog<_MovementInput>(
      context: context,
      builder: (_) => _MovementDialog(products: products),
    );
    if (payload == null || !mounted) return;

    try {
      await _controller.registerMovement(
        productId: payload.productId,
        type: payload.type,
        quantity: payload.quantity,
        reason: payload.reason,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mouvement de stock enregistré.'),
          backgroundColor: _primary,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_messageErreur(error)),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _messageErreur(Object error) {
    final message = error.toString().replaceFirst('Exception: ', '');
    if (message.contains('23514') || message.contains('négatif')) {
      return 'Le stock ne peut pas devenir négatif.';
    }
    if (message.contains('42501') || message.contains('Accès refusé')) {
      return 'Vous n’avez pas le droit de modifier le stock.';
    }
    return 'Impossible d’enregistrer le mouvement : $message';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final lowStock = _controller.lowStockProducts;
        return Scaffold(
          backgroundColor: const Color(0xFFF5F8F8),
          appBar: AppBar(
            title: const Text('Stock'),
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                tooltip: 'Actualiser',
                onPressed: _controller.loading ? null : _controller.load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Row(
                children: [
                  _TabButton(
                    title: 'Alertes (${lowStock.length})',
                    selected: _selectedTab == 0,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                  _TabButton(
                    title: 'Historique',
                    selected: _selectedTab == 1,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ],
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            onPressed: _controller.loading || _controller.saving
                ? null
                : _ouvrirMouvement,
            icon: const Icon(Icons.add),
            label: const Text('Mouvement'),
          ),
          body: _controller.loading
              ? const Center(child: CircularProgressIndicator(color: _primary))
              : _controller.error != null && _controller.products.isEmpty
                  ? _ErreurStock(
                      message: _messageErreur(_controller.error!),
                      onRetry: _controller.load,
                    )
                  : _selectedTab == 0
                      ? _buildAlertes(lowStock)
                      : _buildHistorique(_controller.movements),
        );
      },
    );
  }

  Widget _buildAlertes(List<Map<String, dynamic>> products) {
    if (products.isEmpty) {
      return const Center(child: Text('Aucun produit sous son seuil d’alerte.'));
    }
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final product = products[index];
          final stock = (product['stock'] as num?)?.toInt() ?? 0;
          final threshold = (product['seuil_alerte'] as num?)?.toInt() ?? 0;
          final category = product['categories'] is Map
              ? (product['categories']['nom'] as String? ?? '')
              : '';
          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFFE8E6),
                child: Icon(Icons.warning_amber_rounded, color: Colors.red),
              ),
              title: Text(product['nom'] as String? ?? 'Produit'),
              subtitle: Text(
                '${product['code'] ?? ''}${category.isEmpty ? '' : ' · $category'}\n'
                'Stock $stock · seuil $threshold',
              ),
              isThreeLine: true,
              trailing: Text(
                '$stock',
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistorique(List<StockMovement> movements) {
    if (movements.isEmpty) {
      return const Center(child: Text('Aucun mouvement enregistré.'));
    }
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: movements.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final movement = movements[index];
          final date = movement.date.toLocal();
          final timestamp =
              '${date.day.toString().padLeft(2, '0')}/'
              '${date.month.toString().padLeft(2, '0')}/'
              '${date.year} ${date.hour.toString().padLeft(2, '0')}:'
              '${date.minute.toString().padLeft(2, '0')}';
          final sign = movement.quantity > 0 ? '+' : '';
          return Card(
            child: ListTile(
              leading: Icon(
                movement.quantity > 0
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: movement.quantity > 0 ? Colors.green : Colors.red,
              ),
              title: Text(movement.productName ?? 'Produit supprimé'),
              subtitle: Text(
                '${movement.typeLabel} · $timestamp\n'
                'Stock ${movement.stockBefore} → ${movement.stockAfter}'
                '${movement.authorName == null ? '' : ' · ${movement.authorName}'}'
                '${movement.reason == null ? '' : '\n${movement.reason}'}',
              ),
              isThreeLine: true,
              trailing: Text(
                '$sign${movement.quantity}',
                style: TextStyle(
                  color: movement.quantity > 0 ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          height: 52,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? Colors.white : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(title, style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}

class _MovementInput {
  const _MovementInput({
    required this.productId,
    required this.type,
    required this.quantity,
    this.reason,
  });

  final int productId;
  final String type;
  final int quantity;
  final String? reason;
}

class _MovementDialog extends StatefulWidget {
  const _MovementDialog({required this.products});

  final List<Map<String, dynamic>> products;

  @override
  State<_MovementDialog> createState() => _MovementDialogState();
}

class _MovementDialogState extends State<_MovementDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController();
  late int _productId;
  String _type = 'entree';

  @override
  void initState() {
    super.initState();
    _productId = (widget.products.first['id'] as num).toInt();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _MovementInput(
        productId: _productId,
        type: _type,
        quantity: int.parse(_quantityController.text.trim()),
        reason: _reasonController.text.trim(),
      ),
    );
  }

  Future<void> _scannerProduit() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ProductCodeScannerPage()),
    );
    if (code == null || !mounted) return;

    final product = widget.products.cast<Map<String, dynamic>?>().firstWhere(
      (item) => item?['code'] == code,
      orElse: () => null,
    );
    if (product == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun produit ne correspond à ce code.')),
      );
      return;
    }
    setState(() => _productId = (product['id'] as num).toInt());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mouvement de stock'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _productId,
                      decoration: const InputDecoration(labelText: 'Produit'),
                      items: widget.products.map((product) {
                        final id = (product['id'] as num).toInt();
                        return DropdownMenuItem(
                          value: id,
                          child: Text(product['nom'] as String? ?? 'Produit'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _productId = value);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Scanner le produit',
                    onPressed: _scannerProduit,
                    icon: const Icon(Icons.document_scanner_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Opération'),
                items: const [
                  DropdownMenuItem(value: 'entree', child: Text('Entrée')),
                  DropdownMenuItem(
                    value: 'ajustement',
                    child: Text('Ajustement'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantityController,
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                decoration: InputDecoration(
                  labelText: _type == 'entree'
                      ? 'Quantité reçue'
                      : 'Variation (+ ou -)',
                  helperText: _type == 'ajustement'
                      ? 'Ex. -2 pour retirer deux unités'
                      : null,
                ),
                validator: (value) {
                  final quantity = int.tryParse((value ?? '').trim());
                  if (quantity == null || quantity == 0) {
                    return 'Saisissez un entier non nul.';
                  }
                  if (_type == 'entree' && quantity < 0) {
                    return 'Une entrée doit être positive.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Motif (facultatif)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
      ],
    );
  }
}

class _ErreurStock extends StatelessWidget {
  const _ErreurStock({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}