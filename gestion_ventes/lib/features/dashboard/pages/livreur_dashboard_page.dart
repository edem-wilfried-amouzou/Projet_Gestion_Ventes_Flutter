
import 'package:flutter/material.dart';

import '../../../core/widgets/logout_button.dart';
import '../../../core/widgets/profile_button.dart';

class LivreurDashboardPage extends StatelessWidget {
  const LivreurDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    const couleurPrincipale = Color(0xFF287C83);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace livreur'),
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
              'Bienvenue, Livreur',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Consultez vos livraisons et mettez à jour leur statut.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 25),
            const Text(
              'Mes livraisons',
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
                _LivreurCard(
                  titre: 'À effectuer',
                  icone: Icons.local_shipping_outlined,
                ),
                _LivreurCard(
                  titre: 'En cours',
                  icone: Icons.delivery_dining,
                ),
                _LivreurCard(
                  titre: 'Terminées',
                  icone: Icons.task_alt,
                ),
                _LivreurCard(
                  titre: 'Historique',
                  icone: Icons.history,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LivreurCard extends StatelessWidget {
  final String titre;
  final IconData icone;

  const _LivreurCard({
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
            textAlign: TextAlign.center,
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
