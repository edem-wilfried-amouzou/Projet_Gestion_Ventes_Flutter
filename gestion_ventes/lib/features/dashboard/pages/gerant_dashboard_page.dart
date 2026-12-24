
import 'package:flutter/material.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/logout_button.dart';
import '../../../core/widgets/profile_button.dart';
import '../../../core/widgets/role_guard.dart';
import '../../products/pages/products_list_page.dart';
import '../../products/pages/stock_page.dart';

class GerantDashboardPage extends StatelessWidget {
  const GerantDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    const couleurPrincipale = Color(0xFF287C83);

    return RoleGuard(
      allowedRoles: const [RoleService.gerant],
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Espace gérant'),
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
              'Bienvenue, Gérant',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Suivez les activités commerciales et gérez votre stock.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 25),
            const Text(
              'Gestion commerciale',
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
                _GerantCard(
                  titre: 'Produits',
                  icone: Icons.inventory_2_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProductsListPage(),
                      ),
                    );
                  },
                ),
                _GerantCard(
                  titre: 'Stock',
                  icone: Icons.warehouse_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StockPage()),
                    );
                  },
                ),
                const _GerantCard(
                  titre: 'Ventes',
                  icone: Icons.point_of_sale,
                ),
                const _GerantCard(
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

class _GerantCard extends StatelessWidget {
  final String titre;
  final IconData icone;
  final VoidCallback? onTap;

  const _GerantCard({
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
