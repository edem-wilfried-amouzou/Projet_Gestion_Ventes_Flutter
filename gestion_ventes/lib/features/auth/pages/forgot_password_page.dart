
import 'package:flutter/material.dart';

import '../../../core/services/auth_service.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _authService = AuthService();

  bool _chargement = false;
  bool _emailEnvoye = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _envoyerLien() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _chargement = true);

    try {
      await _authService.demanderReinitialisation(
        email: _emailController.text,
      );

      if (!mounted) return;

      setState(() => _emailEnvoye = true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AuthService.formaterErreurAuth(e)),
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
    final couleur = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mot de passe oublié'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.lock_reset_rounded,
                  size: 80,
                  color: couleur,
                ),
                const SizedBox(height: 24),

                Text(
                  _emailEnvoye
                      ? 'Consultez votre boîte mail'
                      : 'Réinitialiser votre mot de passe',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),

                const SizedBox(height: 16),

                Text(
                  _emailEnvoye
                      ? 'Si un compte correspond à cette adresse, '
                      'vous recevrez un lien pour choisir un nouveau mot de passe.'
                      : 'Saisissez votre adresse e-mail. '
                      'Nous vous enverrons un lien pour réinitialiser votre mot de passe.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                if (!_emailEnvoye) ...[
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Adresse e-mail',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Veuillez saisir votre adresse e-mail.';
                      }

                      if (!RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(value.trim())) {
                        return 'Adresse e-mail invalide.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 24),

                  FilledButton(
                    onPressed: _chargement ? null : _envoyerLien,
                    child: _chargement
                        ? const CircularProgressIndicator()
                        : const Text('Envoyer le lien'),
                  ),
                ] else ...[
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Retour à la connexion'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
