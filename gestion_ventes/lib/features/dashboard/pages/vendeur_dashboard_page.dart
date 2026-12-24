import 'package:flutter/material.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/logout_button.dart';
import '../../../core/widgets/profile_button.dart';
import '../../../core/widgets/role_guard.dart';
import '../../products/pages/products_list_page.dart';
import '../../products/pages/stock_page.dart';

class VendeurDashboardPage extends StatelessWidget {
  const VendeurDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    const couleurPrincipale = Color(0xFF287C83);

    return RoleGuard(
      allowedRoles: const [RoleService.vendeur],
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Espace vendeur'),
        backgroundColor: couleurPrincipale,
        foregroundColor: Colors.white,
        actions: const [ProfileButton(), LogoutButton()],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bienvenue, Vendeur',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enregistrez vos ventes et consultez les produits disponibles.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 25),
            const Text(
              'Mes activités',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                const _VendeurCard(
                  titre: 'Nouvelle vente',
                  icone: Icons.add_shopping_cart,
                ),
                const _VendeurCard(
                  titre: 'Mes ventes',
                  icone: Icons.receipt_long_outlined,
                ),
                _VendeurCard(
                  titre: 'Produits',
                  icone: Icons.inventory_2_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const ProductsListPage(lectureSeule: true),
                      ),
                    );
                  },
                ),
                _VendeurCard(
                  titre: 'Stock',
                  icone: Icons.warehouse_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StockPage(lectureSeule: true)),
                    );
                  },
                ),
                const _VendeurCard(
                  titre: 'Clients',
                  icone: Icons.people_outline,
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _VendeurCard extends StatelessWidget {
  final String titre;
  final IconData icone;
  final VoidCallback? onTap;

  const _VendeurCard({
    required this.titre,
    required this.icone,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icone,
              size: 35,
              color: const Color(0xFF287C83),
            ),
            const SizedBox(height: 12),
            Text(
              titre,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}