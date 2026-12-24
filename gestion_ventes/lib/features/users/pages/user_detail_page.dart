import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/role_service.dart';
import '../../../core/widgets/role_guard.dart';
import '../services/user_management_service.dart';

class UserDetailPage extends StatefulWidget {
  const UserDetailPage({
    super.key,
    required this.utilisateur,
    this.onToggleActive,
  });

  final Map<String, dynamic> utilisateur;

  /// Callback injectable pour tester l'activation/désactivation.
  final Future<void> Function(bool actif)? onToggleActive;

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _formKey = GlobalKey<FormState>();
  final _service = UserManagementService();

  late final TextEditingController _nomController;
  late final TextEditingController _telephoneController;
  String? _roleActuel;
  late bool _actif;
  String? _photoPath;
  String? _photoUrlSignee;

  bool _enregistrement = false;
  bool _aModifie = false;

  String get _userId => widget.utilisateur['id'] as String;
  bool get _estSoiMeme => _userId == _service.utilisateurConnecteId;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController(
      text: widget.utilisateur['nom'] as String? ?? '',
    );
    _telephoneController = TextEditingController(
      text: widget.utilisateur['telephone'] as String? ?? '',
    );
    _roleActuel = RoleService.normaliserRole(
      widget.utilisateur['role'] as String?,
    );
    _actif = widget.utilisateur['actif'] == true;
    _photoPath = widget.utilisateur['photo'] as String?;
    _chargerPhotoSignee();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }

  Future<void> _chargerPhotoSignee() async {
    try {
      final url = await _service.obtenirUrlPhotoSignee(_photoPath);
      if (mounted) {
        setState(() => _photoUrlSignee = url);
      }
    } catch (_) {
      // L'absence de photo ou d'accès reste silencieuse avec repli sur l'initiale.
    }
  }

  Future<void> _enregistrerProfil() async {
    if (_enregistrement || !_formKey.currentState!.validate()) return;

    setState(() => _enregistrement = true);
    try {
      await _service.mettreAJourProfil(
        userId: _userId,
        nom: _nomController.text,
        telephone: _telephoneController.text,
      );
      _aModifie = true;
      if (!mounted) return;
      _afficherMessage('Informations mises à jour.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur : $e', erreur: true);
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<void> _changerRole(String? nouveauRole) async {
    if (nouveauRole == null || nouveauRole == _roleActuel) return;
    if (_estSoiMeme) {
      _afficherMessage(
        'Vous ne pouvez pas modifier votre propre rôle.',
        erreur: true,
      );
      return;
    }

    final confirme = await _confirmer(
      titre: 'Changer le rôle',
      message:
          'Attribuer le rôle "${RoleService.nomRole(nouveauRole)}" à cet utilisateur ?',
    );
    if (!confirme) return;

    setState(() => _enregistrement = true);
    try {
      await _service.changerRole(userId: _userId, nouveauRole: nouveauRole);
      _aModifie = true;
      if (!mounted) return;
      setState(() => _roleActuel = nouveauRole);
      _afficherMessage('Rôle mis à jour.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur : $e', erreur: true);
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<void> _basculerStatut(bool valeur) async {
    if (_estSoiMeme && !valeur) {
      _afficherMessage(
        'Vous ne pouvez pas désactiver votre propre compte.',
        erreur: true,
      );
      return;
    }

    final confirme = await _confirmer(
      titre: valeur ? 'Activer le compte' : 'Désactiver le compte',
      message: valeur
          ? 'Réactiver l’accès de cet utilisateur ?'
          : 'Désactiver ce compte empêchera l’utilisateur de se connecter.',
    );
    if (!confirme) return;

    setState(() => _enregistrement = true);
    try {
      if (widget.onToggleActive != null) {
        await widget.onToggleActive!(valeur);
      } else {
        await _service.changerStatutActif(userId: _userId, actif: valeur);
      }
      _aModifie = true;
      if (!mounted) return;
      setState(() => _actif = valeur);
      _afficherMessage(
        valeur ? 'Compte activé.' : 'Compte désactivé.',
      );
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur : $e', erreur: true);
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<void> _changerPhoto() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (image == null) return;

    setState(() => _enregistrement = true);
    try {
      final bytes = await image.readAsBytes();
      final parts = image.name.split('.');
      final ext = parts.length > 1 ? parts.last : 'jpg';
      final chemin = await _service.televerserPhotoProfil(
        userId: _userId,
        bytes: bytes,
        extension: ext,
        ancienChemin: _photoPath,
      );
      _photoPath = chemin;
      _aModifie = true;
      await _chargerPhotoSignee();
      if (!mounted) return;
      _afficherMessage('Photo de profil mise à jour.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur photo : $e', erreur: true);
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  Future<bool> _confirmer({
    required String titre,
    required String message,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titre),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    return res == true;
  }

  void _afficherMessage(String message, {bool erreur = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: erreur ? Colors.red : _couleurPrincipale,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nom = _nomController.text.trim();

    return RoleGuard(
      allowedRoles: const [RoleService.administrateur],
      child: PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_aModifie);
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F8),
        appBar: AppBar(
          title: const Text('Détails utilisateur'),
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
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 48,
                        backgroundColor: _couleurPrincipale.withValues(
                          alpha: 0.15,
                        ),
                        backgroundImage: _photoUrlSignee != null
                            ? NetworkImage(_photoUrlSignee!)
                            : null,
                        child: _photoUrlSignee == null
                            ? Text(
                                nom.isNotEmpty ? nom[0].toUpperCase() : '?',
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: _couleurPrincipale,
                                ),
                              )
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: _couleurPrincipale,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.camera_alt_outlined,
                              size: 18,
                              color: Colors.white,
                            ),
                            onPressed: _enregistrement ? null : _changerPhoto,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nomController,
                  enabled: !_enregistrement,
                  decoration: InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Le nom est obligatoire.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _telephoneController,
                  enabled: !_enregistrement,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Téléphone',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _enregistrement ? null : _enregistrerProfil,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _couleurPrincipale,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Enregistrer les informations'),
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),
                if (_roleActuel == RoleService.administrateur)
                  TextFormField(
                    initialValue: RoleService.nomRole(RoleService.administrateur),
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Rôle',
                      prefixIcon: const Icon(Icons.security_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                else
                  Builder(
                    builder: (context) {
                      final rolesDisponibles = RoleService
                          .rolesPersonnelAttribuables
                          .toSet()
                          .toList();
                      final valeurSelectionnee =
                          (_roleActuel != null &&
                              rolesDisponibles.contains(_roleActuel))
                          ? _roleActuel
                          : null;

                      return DropdownButtonFormField<String>(
                        initialValue: valeurSelectionnee,
                        hint: const Text('Sélectionner un rôle'),
                        decoration: InputDecoration(
                          labelText: 'Rôle',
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
                        onChanged: (_enregistrement || _estSoiMeme)
                            ? null
                            : _changerRole,
                      );
                    },
                  ),
                if (_estSoiMeme) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Vous ne pouvez pas modifier votre propre rôle ni désactiver votre compte.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Compte actif'),
                  subtitle: Text(
                    _actif
                        ? 'L’utilisateur peut se connecter'
                        : 'Accès bloqué',
                  ),
                  value: _actif,
                  onChanged: (_enregistrement || _estSoiMeme)
                      ? null
                      : _basculerStatut,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
