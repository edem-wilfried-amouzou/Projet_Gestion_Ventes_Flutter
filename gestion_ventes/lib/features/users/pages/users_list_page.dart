import 'package:flutter/material.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/role_guard.dart';
import '../services/user_management_service.dart';
import 'create_user_page.dart';
import 'user_detail_page.dart';

class UsersListPage extends StatefulWidget {
  const UsersListPage({
    super.key,
    this.loadUsers,
  });

  /// Permet d'injecter le chargement des utilisateurs dans les tests.
  final Future<List<Map<String, dynamic>>> Function()? loadUsers;

  @override
  State<UsersListPage> createState() => _UsersListPageState();
}

class _UsersListPageState extends State<UsersListPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _utilisateurs = [];
  bool _chargement = true;
  String? _erreur;
  String? _roleFiltre;
  bool? _actifFiltre;

  @override
  void initState() {
    super.initState();
    _chargerUtilisateurs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _chargerUtilisateurs() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      final liste = widget.loadUsers != null
          ? await widget.loadUsers!()
          : await UserManagementService().listerUtilisateurs();

      if (!mounted) return;
      setState(() {
        _utilisateurs = liste;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = 'Impossible de charger les utilisateurs : $e';
        _chargement = false;
      });
    }
  }

  List<Map<String, dynamic>> get _utilisateursFiltres {
    return UserManagementService.filtrerUtilisateurs(
      _utilisateurs,
      _searchController.text,
      roleFiltre: _roleFiltre,
      actifFiltre: _actifFiltre,
    );
  }

  Color _couleurRole(String? role) {
    switch (role) {
      case RoleService.administrateur:
        return const Color(0xFF287C83);
      case RoleService.gerant:
        return Colors.indigo;
      case RoleService.vendeur:
        return Colors.teal;
      case RoleService.livreur:
        return Colors.deepOrange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtres = _utilisateursFiltres;

    return RoleGuard(
      allowedRoles: const [RoleService.administrateur],
      child: Scaffold(
      backgroundColor: const Color(0xFFF5F8F8),
      appBar: AppBar(
        title: const Text('Gestion du personnel'),
        backgroundColor: _couleurPrincipale,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
            onPressed: _chargerUtilisateurs,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _couleurPrincipale,
        foregroundColor: Colors.white,
        onPressed: () async {
          final cree = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const CreateUserPage()),
          );
          if (cree == true) {
            _chargerUtilisateurs();
          }
        },
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Créer un utilisateur'),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Rechercher par nom, téléphone ou rôle...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('Tous'),
                        selected: _roleFiltre == null && _actifFiltre == null,
                        onSelected: (_) {
                          setState(() {
                            _roleFiltre = null;
                            _actifFiltre = null;
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      for (final role in const [
                        RoleService.administrateur,
                        RoleService.gerant,
                        RoleService.vendeur,
                        RoleService.livreur,
                      ]) ...[
                        FilterChip(
                          label: Text(RoleService.nomRole(role)),
                          selected: _roleFiltre == role,
                          onSelected: (selected) {
                            setState(() {
                              _roleFiltre = selected ? role : null;
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                      FilterChip(
                        label: const Text('Actifs'),
                        selected: _actifFiltre == true,
                        onSelected: (selected) {
                          setState(() {
                            _actifFiltre = selected ? true : null;
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const Text('Désactivés'),
                        selected: _actifFiltre == false,
                        onSelected: (selected) {
                          setState(() {
                            _actifFiltre = selected ? false : null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _chargement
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
                              const Icon(
                                Icons.error_outline,
                                size: 48,
                                color: Colors.red,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _erreur!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: _chargerUtilisateurs,
                                child: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filtres.isEmpty
                        ? const Center(
                            child: Text(
                              'Aucun utilisateur trouvé.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _chargerUtilisateurs,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                              itemCount: filtres.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final user = filtres[index];
                                final nom = (user['nom'] as String? ?? 'Sans nom');
                                final telephone =
                                    user['telephone'] as String? ?? '';
                                final role = user['role'] as String? ?? '';
                                final actif = user['actif'] == true;
                                final couleurRole = _couleurRole(role);

                                return Card(
                                  elevation: 1,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: couleurRole.withValues(
                                        alpha: 0.15,
                                      ),
                                      child: Text(
                                        nom.isNotEmpty
                                            ? nom[0].toUpperCase()
                                            : '?',
                                        style: TextStyle(
                                          color: couleurRole,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      nom,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (telephone.isNotEmpty)
                                          Text(telephone),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            _Badge(
                                              label: RoleService.nomRole(role),
                                              color: couleurRole,
                                            ),
                                            _Badge(
                                              label: actif
                                                  ? 'Actif'
                                                  : 'Désactivé',
                                              color: actif
                                                  ? Colors.green
                                                  : Colors.red,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () async {
                                      final modifie = await Navigator.push<bool>(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              UserDetailPage(utilisateur: user),
                                        ),
                                      );
                                      if (modifie == true) {
                                        _chargerUtilisateurs();
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
