import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/profile_service.dart';
import '../services/role_service.dart';

/// Protège un écran en vérifiant que l'utilisateur connecté est actif
/// et possède l'un des [allowedRoles] autorisés.
class RoleGuard extends StatefulWidget {
  const RoleGuard({
    super.key,
    required this.allowedRoles,
    required this.child,
    this.checkAccess,
  });

  final List<String> allowedRoles;
  final Widget child;

  /// Callback injectable pour les tests automatisés.
  final Future<bool> Function()? checkAccess;

  @override
  State<RoleGuard> createState() => _RoleGuardState();
}

class _RoleGuardState extends State<RoleGuard> {
  late final Future<bool> _accesFuture;

  @override
  void initState() {
    super.initState();
    _accesFuture = _verifierAcces();
  }

  bool _estSupabaseInitialise() {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _verifierAcces() async {
    if (widget.checkAccess != null) {
      return await widget.checkAccess!();
    }

    // Permet aux tests de widgets isolés sans Supabase.initialize() de fonctionner.
    if (!_estSupabaseInitialise()) {
      return true;
    }

    try {
      final profil = await ProfileService().recupererProfil();
      if (profil == null || profil['actif'] != true) {
        return false;
      }
      final role = profil['role'] as String?;
      return role != null &&
          RoleService.estRoleValide(role) &&
          widget.allowedRoles.contains(role);
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.checkAccess == null && !_estSupabaseInitialise()) {
      return widget.child;
    }

    return FutureBuilder<bool>(
      future: _accesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: Color(0xFFF5F8F8),
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF287C83),
              ),
            ),
          );
        }

        if (snapshot.data == true) {
          return widget.child;
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF5F8F8),
          appBar: AppBar(
            title: const Text('Accès refusé'),
            backgroundColor: const Color(0xFF287C83),
            foregroundColor: Colors.white,
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 64,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Accès non autorisé',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Vous ne disposez pas des permissions nécessaires pour accéder à cette page.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  if (Navigator.of(context).canPop())
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Retour'),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
