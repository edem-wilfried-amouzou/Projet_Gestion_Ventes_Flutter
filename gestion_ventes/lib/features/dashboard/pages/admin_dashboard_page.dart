import 'package:flutter/material.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/logout_button.dart';
import '../../../core/widgets/profile_button.dart';
import '../../../core/widgets/role_guard.dart';
import '../../products/pages/products_list_page.dart';
import '../../products/pages/stock_page.dart';
import '../../users/pages/users_list_page.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    const couleurPrincipale = Color(0xFF287C83);

    return RoleGuard(
      allowedRoles: const [RoleService.administrateur],
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Espace administrateur'),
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
              'Bienvenue, Administrateur',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Gérez et supervisez votre système de gestion des ventes.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 25),

            const Text(
              'Vue générale',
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
                _DashboardCard(
                  titre: 'Gestion du personnel',
                  icone: Icons.people_outline,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UsersListPage(),
                      ),
                    );
                  },
                ),
                _DashboardCard(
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
                _DashboardCard(
                  titre: 'Stock',
                  icone: Icons.warehouse_outlined,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const StockPage()),
                    );
                  },
                ),
                const _DashboardCard(
                  titre: 'Ventes',
                  icone: Icons.point_of_sale,
                ),
                const _DashboardCard(
                  titre: 'Livraisons',
                  icone: Icons.local_shipping_outlined,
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

class _DashboardCard extends StatelessWidget {
  final String titre;
  final IconData icone;
  final VoidCallback? onTap;

  const _DashboardCard({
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