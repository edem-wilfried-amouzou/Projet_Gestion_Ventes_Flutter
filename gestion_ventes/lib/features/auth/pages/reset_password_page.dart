import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/auth_service.dart';
import 'login_page.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({
    super.key,
    this.isRecoveryFlow = true,
    this.hasValidSession,
    this.onUpdatePassword,
    this.onSignOut,
    this.onRecoveryComplete,
  });

  /// Indique si la page a été ouverte via un flux de récupération Supabase.
  final bool isRecoveryFlow;

  /// Permet de vérifier la présence d'une session valide (injectable en test).
  final bool Function()? hasValidSession;

  /// Action de mise à jour du mot de passe (injectable en test).
  final Future<void> Function(String nouveauMotDePasse)? onUpdatePassword;

  /// Action de fin de session de récupération (injectable en test).
  final Future<void> Function()? onSignOut;

  /// Callback appelé après la fin du parcours (injectable en test).
  final VoidCallback? onRecoveryComplete;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _chargement = false;
  bool _masquerMotDePasse = true;
  bool _masquerConfirmation = true;
  String? _messageErreur;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _verifierSessionValide() {
    if (widget.hasValidSession != null) {
      return widget.hasValidSession!();
    }
    return AuthService().sessionActuelle != null;
  }

  String _formaterErreur(Object error) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('same password') ||
          msg.contains('different from the old password')) {
        return 'Le nouveau mot de passe doit être différent de l’ancien.';
      }
      if (msg.contains('expired') ||
          msg.contains('invalid') ||
          msg.contains('session')) {
        return 'Votre lien de récupération est invalide ou a expiré. '
            'Veuillez demander un nouveau lien.';
      }
      if (msg.contains('weak') || msg.contains('at least')) {
        return 'Le mot de passe choisi est trop faible (minimum 6 caractères).';
      }
      return error.message;
    }

    if (error is TimeoutException) {
      return 'Délai d’attente dépassé. Vérifiez votre connexion internet.';
    }

    return 'Impossible de modifier le mot de passe. '
        'Vérifiez votre connexion et réessayez.';
  }

  Future<void> _modifierMotDePasse() async {
    if (_chargement) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _messageErreur = null;
    });

    if (!_verifierSessionValide()) {
      setState(() {
        _messageErreur = 'Session de récupération invalide ou expirée. '
            'Veuillez demander un nouveau lien.';
      });
      return;
    }

    setState(() => _chargement = true);

    try {
      final nouveauMotDePasse = _passwordController.text;
      if (widget.onUpdatePassword != null) {
        await widget.onUpdatePassword!(nouveauMotDePasse);
      } else {
        await AuthService().mettreAJourMotDePasse(
          nouveauMotDePasse: nouveauMotDePasse,
        );
      }

      if (widget.isRecoveryFlow) {
        if (widget.onSignOut != null) {
          await widget.onSignOut!();
        } else {
          await AuthService().seDeconnecter();
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Mot de passe modifié avec succès. '
            'Vous pouvez maintenant vous connecter.',
          ),
          backgroundColor: Color(0xFF287C83),
        ),
      );

      if (widget.onRecoveryComplete != null) {
        widget.onRecoveryComplete!();
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/login'),
            builder: (_) => const LoginPage(),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messageErreur = _formaterErreur(e);
      });
    } finally {
      if (mounted) {
        setState(() => _chargement = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const couleurPrincipale = Color(0xFF287C83);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F8),
      appBar: AppBar(
        title: const Text('Nouveau mot de passe'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.lock_reset_rounded,
                    size: 75,
                    color: couleurPrincipale,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Définir un nouveau mot de passe',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: couleurPrincipale,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choisissez un nouveau mot de passe sécurisé pour votre compte.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 32),
                  if (_messageErreur != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: Colors.red.shade700,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _messageErreur!,
                              style: TextStyle(color: Colors.red.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _masquerMotDePasse,
                    enabled: !_chargement,
                    decoration: InputDecoration(
                      labelText: 'Nouveau mot de passe',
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
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez saisir un nouveau mot de passe.';
                      }
                      if (value.length < 6) {
                        return 'Le mot de passe doit contenir au moins 6 caractères.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _masquerConfirmation,
                    enabled: !_chargement,
                    decoration: InputDecoration(
                      labelText: 'Confirmer le mot de passe',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _masquerConfirmation
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _masquerConfirmation = !_masquerConfirmation;
                          });
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Veuillez confirmer votre mot de passe.';
                      }
                      if (value != _passwordController.text) {
                        return 'Les deux mots de passe ne correspondent pas.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _chargement ? null : _modifierMotDePasse,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: couleurPrincipale,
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
                              'Modifier mon mot de passe',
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
      ),
    );
  }
}
