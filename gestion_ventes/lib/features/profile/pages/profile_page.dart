import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/profile_service.dart';
import '../../../core/services/role_service.dart';
import '../../auth/pages/reset_password_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.loadProfile,
    this.onUpdateProfile,
    this.onUploadPhoto,
    this.getSignedPhotoUrl,
    this.onChangePassword,
  });

  /// Actions injectables pour les tests automatisés.
  final Future<Map<String, dynamic>?> Function()? loadProfile;
  final Future<void> Function({required String nom, String? telephone})?
      onUpdateProfile;
  final Future<String> Function({
    required Uint8List bytes,
    required String extension,
    String? ancienChemin,
  })? onUploadPhoto;
  final Future<String?> Function(String? photoPath)? getSignedPhotoUrl;
  final VoidCallback? onChangePassword;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _couleurPrincipale = Color(0xFF287C83);

  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _telephoneController = TextEditingController();

  bool _chargement = true;
  bool _enregistrement = false;
  String? _erreur;
  String _role = '';
  String? _email;
  String? _photoPath;
  String? _photoUrlSignee;

  @override
  void initState() {
    super.initState();
    _chargerProfil();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }

  Future<void> _chargerProfil() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      final profil = widget.loadProfile != null
          ? await widget.loadProfile!()
          : await ProfileService().recupererProfil();

      if (profil == null) {
        throw Exception('Profil introuvable.');
      }

      _nomController.text = profil['nom'] as String? ?? '';
      _telephoneController.text = profil['telephone'] as String? ?? '';
      _role = profil['role'] as String? ?? '';
      _email = profil['email'] as String?;
      _photoPath = profil['photo'] as String?;

      await _chargerPhotoSignee();

      if (!mounted) return;
      setState(() => _chargement = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.toString().replaceFirst('Exception: ', '');
        _chargement = false;
      });
    }
  }

  Future<void> _chargerPhotoSignee() async {
    if (_photoPath == null || _photoPath!.trim().isEmpty) {
      _photoUrlSignee = null;
      return;
    }

    try {
      final url = widget.getSignedPhotoUrl != null
          ? await widget.getSignedPhotoUrl!(_photoPath)
          : await ProfileService().obtenirUrlPhotoSignee(_photoPath);
      if (mounted) {
        setState(() => _photoUrlSignee = url);
      }
    } catch (_) {
      // Repli silencieux sur l'initiale si l'URL signée échoue.
    }
  }

  Future<void> _enregistrerProfil() async {
    if (_enregistrement || !_formKey.currentState!.validate()) return;

    setState(() => _enregistrement = true);

    try {
      if (widget.onUpdateProfile != null) {
        await widget.onUpdateProfile!(
          nom: _nomController.text,
          telephone: _telephoneController.text,
        );
      } else {
        await ProfileService().mettreAJourMonProfil(
          nom: _nomController.text,
          telephone: _telephoneController.text,
        );
      }

      if (!mounted) return;
      _afficherMessage('Profil mis à jour avec succès.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage(
        e.toString().replaceFirst('Exception: ', ''),
        erreur: true,
      );
    } finally {
      if (mounted) {
        setState(() => _enregistrement = false);
      }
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

      final chemin = widget.onUploadPhoto != null
          ? await widget.onUploadPhoto!(
              bytes: bytes,
              extension: ext,
              ancienChemin: _photoPath,
            )
          : await ProfileService().televerserMaPhoto(
              bytes: bytes,
              extension: ext,
              ancienChemin: _photoPath,
            );

      _photoPath = chemin;
      await _chargerPhotoSignee();

      if (!mounted) return;
      _afficherMessage('Photo de profil mise à jour.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage(
        'Erreur lors du chargement de la photo : $e',
        erreur: true,
      );
    } finally {
      if (mounted) {
        setState(() => _enregistrement = false);
      }
    }
  }

  void _ouvrirModificationMotDePasse() {
    if (widget.onChangePassword != null) {
      widget.onChangePassword!();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResetPasswordPage(
          isRecoveryFlow: false,
          onRecoveryComplete: () {
            if (mounted) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
    );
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

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F8),
      appBar: AppBar(
        title: const Text('Mon profil'),
        backgroundColor: _couleurPrincipale,
        foregroundColor: Colors.white,
      ),
      body: _chargement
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
                        Text(_erreur!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _chargerProfil,
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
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
                                        nom.isNotEmpty
                                            ? nom[0].toUpperCase()
                                            : '?',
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
                                    tooltip: 'Changer la photo',
                                    icon: const Icon(
                                      Icons.camera_alt_outlined,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                    onPressed:
                                        _enregistrement ? null : _changerPhoto,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Chip(
                            label: Text(RoleService.nomRole(_role)),
                            backgroundColor: _couleurPrincipale.withValues(
                              alpha: 0.12,
                            ),
                            labelStyle: const TextStyle(
                              color: _couleurPrincipale,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_email != null && _email!.isNotEmpty) ...[
                          TextFormField(
                            initialValue: _email,
                            readOnly: true,
                            decoration: InputDecoration(
                              labelText: 'Adresse e-mail',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _nomController,
                          enabled: !_enregistrement,
                          decoration: InputDecoration(
                            labelText: 'Nom complet *',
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
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed:
                                _enregistrement ? null : _enregistrerProfil,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _couleurPrincipale,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _enregistrement
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text('Enregistrer les modifications'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _enregistrement
                              ? null
                              : _ouvrirModificationMotDePasse,
                          icon: const Icon(Icons.lock_reset_rounded),
                          label: const Text('Modifier mon mot de passe'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
