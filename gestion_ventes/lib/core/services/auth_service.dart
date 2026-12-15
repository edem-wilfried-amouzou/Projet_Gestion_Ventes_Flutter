import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Connexion d'un utilisateur
  Future<AuthResponse> seConnecter({
    required String email,
    required String motDePasse,
  }) async {
    return await _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: motDePasse,
    );
  }

  // Déconnexion
  Future<void> seDeconnecter() async {
    await _supabase.auth.signOut();
  }

  // Récupérer l'utilisateur actuellement connecté
  User? get utilisateurActuel {
    return _supabase.auth.currentUser;
  }

  // Vérifier si un utilisateur est connecté
  bool get estConnecte {
    return utilisateurActuel != null;
  }
  Future<void> demanderReinitialisation({
    required String email,
  }) async {
    await _supabase.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: 'com.gestionventes://reset-password',
    );
  }
}