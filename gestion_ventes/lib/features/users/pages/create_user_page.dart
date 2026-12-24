import 'package:flutter/material.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/role_guard.dart';
import '../services/user_management_service.dart';

class CreateUserPage extends StatefulWidget {
  const CreateUserPage({
    super.key,
    this.onCreateUser,
  });

  /// Action de création injectable pour les tests.
  final Future<void> Function({
    required String email,
    required String password,
    required String nom,
    String? telephone,
    required String role,
  })? onCreateUser;

  @override
  State<CreateUserPage> createState() => _CreateUserPageState();
}

class _CreateUserPageState extends State<CreateUserPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _passwordController = TextEditingController();

  String _roleSelectionne = RoleService.vendeur;
  bool _actif = true;
  bool _envoyerLienInvitation = true;
  bool _masquerMotDePasse = true;
  bool _chargement = false;

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String get _nomComplet =>
      '${_prenomController.text.trim()} ${_nomController.text.trim()}'.trim();

  Future<void> _creerCompte() async {
    if (_chargement || !_formKey.currentState!.validate()) return;

    setState(() => _chargement = true);

    try {
      var lienEnvoye = false;
      if (widget.onCreateUser != null) {
        await widget.onCreateUser!(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          nom: _nomComplet,
          telephone: _telephoneController.text.trim(),
          role: _roleSelectionne,
        );
      } else {
        lienEnvoye = await UserManagementService().creerUtilisateur(
          email: _emailController.text,
          password: _envoyerLienInvitation ? null : _passwordController.text,
          nom: _nomComplet,
          telephone: _telephoneController.text,
          role: _roleSelectionne,
          actif: _actif,
          envoyerLienMotDePasse: _envoyerLienInvitation,
        );
      }

      if (!mounted) return;

      final message = _envoyerLienInvitation
          ? (lienEnvoye
                ? 'Compte créé. Un lien sécurisé pour définir le mot de passe a été envoyé par e-mail.'
                : 'Compte créé. Utilisez « Mot de passe oublié » pour que l’employé définisse son mot de passe.')
          : 'Compte utilisateur créé avec succès.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _couleurPrincipale,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _chargement = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RoleGuard(
      allowedRoles: const [RoleService.administrateur],
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F8),
        appBar: AppBar(
          title: const Text('Créer un utilisateur'),
          backgroundColor: _couleurPrincipale,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _prenomController,
                        enabled: !_chargement,
                        decoration: InputDecoration(
                          labelText: 'Prénom *',
                          prefixIcon: const Icon(Icons.person_outline),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Prénom requis.';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _nomController,
                        enabled: !_chargement,
                        decoration: InputDecoration(
                          labelText: 'Nom *',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Nom requis.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  enabled: !_chargement,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Adresse e-mail *',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Veuillez saisir une adresse e-mail.';
                    }
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(v.trim())) {
                      return 'Adresse e-mail invalide.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _telephoneController,
                  enabled: !_chargement,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final rolesDisponibles = RoleService
                        .rolesPersonnelAttribuables
                        .toSet()
                        .toList();
                    final valeurSelectionnee =
                        rolesDisponibles.contains(_roleSelectionne)
                        ? _roleSelectionne
                        : rolesDisponibles.first;

                    return DropdownButtonFormField<String>(
                      initialValue: valeurSelectionnee,
                      decoration: InputDecoration(
                        labelText: 'Rôle *',
                        prefixIcon: const Icon(Icons.security_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: rolesDisponibles
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(RoleService.nomRole(r)),
                            ),
                          )
                          .toList(),
                      onChanged: _chargement
                          ? null
                          : (v) {
                              if (v != null) {
                                setState(() => _roleSelectionne = v);
                              }
                            },
                    );
                  },
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  dense: true,
                  title: const Text('Lien sécurisé par e-mail'),
                  subtitle: const Text(
                    'L’employé définira lui-même son mot de passe',
                  ),
                  value: _envoyerLienInvitation,
                  onChanged: _chargement
                      ? null
                      : (v) => setState(() => _envoyerLienInvitation = v),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                if (!_envoyerLienInvitation) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    enabled: !_chargement,
                    obscureText: _masquerMotDePasse,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe provisoire *',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _masquerMotDePasse
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _masquerMotDePasse = !_masquerMotDePasse;
                          });
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (v) {
                      if (_envoyerLienInvitation) return null;
                      if (v == null || v.isEmpty) {
                        return 'Veuillez saisir un mot de passe.';
                      }
                      if (v.length < 6) {
                        return 'Minimum 6 caractères.';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                SwitchListTile(
                  dense: true,
                  title: const Text('Compte actif'),
                  subtitle: Text(
                    _actif
                        ? 'Accès autorisé dès la création'
                        : 'Compte créé en statut désactivé',
                  ),
                  value: _actif,
                  onChanged: _chargement
                      ? null
                      : (v) => setState(() => _actif = v),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _creerCompte,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _couleurPrincipale,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _chargement
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Créer le compte',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
