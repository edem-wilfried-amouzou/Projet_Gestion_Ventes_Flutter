import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService({SupabaseClient? client}) : _client = client;

  /// Empêche la redirection automatique sur `signedOut` lorsque `LoginPage`
  /// déconnecte elle-même un compte désactivé afin de conserver le message d'erreur.
  static bool ignorerProchainSignedOut = false;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Formate les erreurs d'authentification en messages clairs pour l'utilisateur.
  static String formaterErreurAuth(Object error) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials') ||
          msg.contains('invalid_credentials')) {
        return 'Adresse e-mail ou mot de passe incorrect.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Votre adresse e-mail n’est pas encore confirmée.';
      }
      if (msg.contains('too many requests') || msg.contains('rate limit')) {
        return 'Trop de tentatives. Veuillez patienter quelques instants.';
      }
      if (msg.contains('same password') ||
          msg.contains('different from the old password')) {
        return 'Le nouveau mot de passe doit être différent de l’ancien.';
      }
      if (msg.contains('expired') ||
          msg.contains('invalid') ||
          msg.contains('session')) {
        return 'Votre session ou lien est invalide ou a expiré.';
      }
      if (msg.contains('weak') || msg.contains('at least')) {
        return 'Le mot de passe est trop faible (minimum 6 caractères).';
      }
      if (msg.contains('network') || msg.contains('socket')) {
        return 'Erreur réseau. Vérifiez votre connexion internet.';
      }
      return error.message;
    }

    if (error is TimeoutException) {
      return 'Délai d’attente dépassé. Vérifiez votre connexion internet.';
    }

    if (error is SocketException) {
      return 'Impossible de joindre le serveur. Vérifiez votre connexion internet.';
    }

    final texte = error.toString().replaceFirst('Exception: ', '').trim();
    if (texte.isEmpty) {
      return 'Une erreur inattendue est survenue.';
    }
    return texte;
  }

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