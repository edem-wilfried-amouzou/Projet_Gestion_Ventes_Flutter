
import 'package:flutter/material.dart';

import '../../../core/widgets/logout_button.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    const couleurPrincipale = Color(0xFF287C83);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace administrateur'),
        backgroundColor: couleurPrincipale,
        foregroundColor: Colors.white,
        actions: const [LogoutButton()],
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
              children: const [
                _DashboardCard(
                  titre: 'Utilisateurs',
                  icone: Icons.people_outline,
                ),
                _DashboardCard(
                  titre: 'Produits',
                  icone: Icons.inventory_2_outlined,
                ),
                _DashboardCard(
                  titre: 'Ventes',
                  icone: Icons.point_of_sale,
                ),
                _DashboardCard(
                  titre: 'Livraisons',
                  icone: Icons.local_shipping_outlined,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String titre;
  final IconData icone;

  const _DashboardCard({
    required this.titre,
    required this.icone,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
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
    );
  }
}
