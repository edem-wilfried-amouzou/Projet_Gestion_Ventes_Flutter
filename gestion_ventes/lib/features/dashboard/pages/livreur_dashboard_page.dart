import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/logout_button.dart';
import '../../../core/widgets/profile_button.dart';
import '../../../core/widgets/role_guard.dart';
import '../../deliveries/controllers/delivery_controller.dart';
import '../../deliveries/pages/deliveries_list_page.dart';

class LivreurDashboardPage extends StatefulWidget {
  const LivreurDashboardPage({
    super.key,
    this.controller,
  });

  final DeliveryController? controller;

  @override
  State<LivreurDashboardPage> createState() => _LivreurDashboardPageState();
}

class _LivreurDashboardPageState extends State<LivreurDashboardPage> {
  late final DeliveryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? DeliveryController();
    _controller.addListener(_onChanged);

    if (widget.controller != null || _estSupabaseInitialise()) {
      _controller.chargerLivraisons();
    }
  }

  bool _estSupabaseInitialise() {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _ouvrirListe(String categorie) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => DeliveriesListPage(
          initialCategory: categorie,
          controller: _controller,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const couleurPrincipale = Color(0xFF287C83);

    return RoleGuard(
      allowedRoles: const [RoleService.livreur],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Espace livreur'),
          backgroundColor: couleurPrincipale,
          foregroundColor: Colors.white,
          actions: const [ProfileButton(), LogoutButton()],
        ),
        body: RefreshIndicator(
          onRefresh: _controller.chargerLivraisons,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Mes livraisons',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _ouvrirListe('toutes'),
                      child: const Text('Tout voir'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.2,
                  children: [
                    _LivreurCard(
                      titre: 'À effectuer',
                      compteur: _controller.nombreAFaire,
                      icone: Icons.local_shipping_outlined,
                      onTap: () => _ouvrirListe('a_faire'),
                    ),
                    _LivreurCard(
                      titre: 'En cours',
                      compteur: _controller.nombreEnCours,
                      icone: Icons.delivery_dining,
                      onTap: () => _ouvrirListe('en_cours'),
                    ),
                    _LivreurCard(
                      titre: 'Terminées',
                      compteur: _controller.nombreTerminees,
                      icone: Icons.task_alt,
                      onTap: () => _ouvrirListe('terminees'),
                    ),
                    _LivreurCard(
                      titre: 'Échouées',
                      compteur: _controller.nombreEchouees,
                      icone: Icons.report_problem_outlined,
                      onTap: () => _ouvrirListe('echouees'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LivreurCard extends StatelessWidget {
  final String titre;
  final int compteur;
  final IconData icone;
  final VoidCallback? onTap;

  const _LivreurCard({
    required this.titre,
    required this.compteur,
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
              size: 32,
              color: const Color(0xFF287C83),
            ),
            const SizedBox(height: 8),
            Text(
              '$compteur',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF287C83),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              titre,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
