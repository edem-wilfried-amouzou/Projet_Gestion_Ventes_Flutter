import 'package:flutter/material.dart';

import '../../features/auth/pages/login_page.dart';
import '../services/auth_service.dart';

class LogoutButton extends StatelessWidget {
  const LogoutButton({
    super.key,
    this.onSignOut,
    this.onLoggedOut,
  });

  /// Action de déconnexion injectable pour les tests.
  final Future<void> Function()? onSignOut;

  /// Callback de redirection post-déconnexion injectable pour les tests.
  final VoidCallback? onLoggedOut;

  Future<void> _confirmerEtDeconnecter(BuildContext context) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (confirme != true || !context.mounted) return;

    try {
      if (onSignOut != null) {
        await onSignOut!();
      } else {
        await AuthService().seDeconnecter();
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la déconnexion : $e'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!context.mounted) return;

    if (onLoggedOut != null) {
      onLoggedOut!();
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          settings: const RouteSettings(name: '/login'),
          builder: (_) => const LoginPage(),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.logout_rounded),
      tooltip: 'Se déconnecter',
      onPressed: () => _confirmerEtDeconnecter(context),
    );
  }
}
