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

  // Session active (utilisée notamment pour vérifier la session de récupération)
  Session? get sessionActuelle {
    return _supabase.auth.currentSession;
  }

  // Flux des événements d'authentification Supabase
  Stream<AuthState> get onAuthStateChange {
    return _supabase.auth.onAuthStateChange;
  }

  Future<void> demanderReinitialisation({
    required String email,
  }) async {
    await _supabase.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: 'com.gestionventes://reset-password',
    );
  }

  // Mettre à jour le mot de passe après validation du lien de récupération
  Future<UserResponse> mettreAJourMotDePasse({
    required String nouveauMotDePasse,
  }) async {
    if (sessionActuelle == null || utilisateurActuel == null) {
      throw const AuthException(
        'Session de récupération invalide ou expirée. '
        'Veuillez demander un nouveau lien.',
      );
    }

    return await _supabase.auth.updateUser(
      UserAttributes(password: nouveauMotDePasse),
    );
  }
}