import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/profile_service.dart';
import '../../../core/services/role_service.dart';

class UserManagementService {
  UserManagementService({SupabaseClient? client}) : _client = client;

  static const String bucketPhotosProfils = ProfileService.bucketPhotosProfils;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;
  ProfileService get _profileService => ProfileService(client: _supabase);

  String? get utilisateurConnecteId {
    try {
      return _supabase.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> listerUtilisateurs() async {
    final response = await _supabase
        .from('profiles')
        .select('id, nom, telephone, photo, role, actif')
        .order('nom', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  }

  static List<Map<String, dynamic>> filtrerUtilisateurs(
    List<Map<String, dynamic>> utilisateurs,
    String recherche, {
    String? roleFiltre,
    bool? actifFiltre,
  }) {
    final terme = recherche.trim().toLowerCase();

    return utilisateurs.where((u) {
      if (roleFiltre != null && roleFiltre.isNotEmpty) {
        if (u['role'] != roleFiltre) return false;
      }
      if (actifFiltre != null) {
        if ((u['actif'] == true) != actifFiltre) return false;
      }
      if (terme.isEmpty) return true;

      final nom = (u['nom'] as String? ?? '').toLowerCase();
      final telephone = (u['telephone'] as String? ?? '').toLowerCase();
      final email = (u['email'] as String? ?? '').toLowerCase();
      final role = RoleService.nomRole(
        u['role'] as String? ?? '',
      ).toLowerCase();

      return nom.contains(terme) ||
          telephone.contains(terme) ||
          email.contains(terme) ||
          role.contains(terme);
    }).toList();
  }

  Future<void> mettreAJourProfil({
    required String userId,
    required String nom,
    String? telephone,
  }) async {
    final nomNettoye = nom.trim();
    if (nomNettoye.isEmpty) {
      throw ArgumentError('Le nom est obligatoire.');
    }

    final telNettoye = telephone?.trim();
    await _supabase
        .from('profiles')
        .update({
          'nom': nomNettoye,
          'telephone': (telNettoye == null || telNettoye.isEmpty)
              ? null
              : telNettoye,
        })
        .eq('id', userId)
        .select('id')
        .single();
  }

  Future<void> changerRole({
    required String userId,
    required String nouveauRole,
  }) async {
    if (!RoleService.rolesPersonnelAttribuables.contains(nouveauRole)) {
      throw ArgumentError(
        'Le rôle administrateur ne peut pas être attribué librement.',
      );
    }
    if (userId == utilisateurConnecteId) {
      throw StateError(
        'Vous ne pouvez pas modifier votre propre rôle.',
      );
    }

    await _supabase
        .from('profiles')
        .update({'role': nouveauRole})
        .eq('id', userId)
        .select('id, role')
        .single();
  }

  Future<void> changerStatutActif({
    required String userId,
    required bool actif,
  }) async {
    if (userId == utilisateurConnecteId && !actif) {
      throw StateError(
        'Vous ne pouvez pas désactiver votre propre compte.',
      );
    }

    await _supabase
        .from('profiles')
        .update({'actif': actif})
        .eq('id', userId)
        .select('id, actif')
        .single();
  }

  Future<String> televerserPhotoProfil({
    required String userId,
    required Uint8List bytes,
    required String extension,
    String? ancienChemin,
  }) {
    return _profileService.televerserPhotoPourUtilisateur(
      userId: userId,
      bytes: bytes,
      extension: extension,
      ancienChemin: ancienChemin,
    );
  }

  Future<String?> obtenirUrlPhotoSignee(String? photoPath) {
    return _profileService.obtenirUrlPhotoSignee(photoPath);
  }

  /// Génère un mot de passe temporaire aléatoire fort (jamais journalisé).
  static String _genererMotDePasseAleatoire() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%';
    final rng = Random.secure();
    return List.generate(18, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  Future<bool> creerUtilisateur({
    required String email,
    String? password,
    required String nom,
    String? telephone,
    required String role,
    bool actif = true,
    bool envoyerLienMotDePasse = true,
  }) async {
    final emailNettoye = email.trim();
    final nomNettoye = nom.trim();
    final motDePasseEffectif = (password != null && password.isNotEmpty)
        ? password
        : _genererMotDePasseAleatoire();

    if (emailNettoye.isEmpty || !emailNettoye.contains('@')) {
      throw ArgumentError('Adresse e-mail invalide.');
    }
    if (motDePasseEffectif.length < 6) {
      throw ArgumentError(
        'Le mot de passe doit contenir au moins 6 caractères.',
      );
    }
    if (nomNettoye.isEmpty) {
      throw ArgumentError('Le nom est obligatoire.');
    }
    if (!RoleService.rolesPersonnelAttribuables.contains(role)) {
      throw ArgumentError(
        'Rôle utilisateur invalide ou non attribuable.',
      );
    }

    try {
      final res = await _supabase.functions.invoke(
        'create-user',
        body: {
          'email': emailNettoye,
          'password': motDePasseEffectif,
          'nom': nomNettoye,
          'telephone': telephone?.trim(),
          'role': role,
          'actif': actif,
        },
      );

      if (res.status >= 400) {
        final data = res.data;
        final msg = (data is Map && data['error'] != null)
            ? data['error'].toString()
            : 'Erreur serveur (${res.status}).';
        throw Exception(msg);
      }

      if (envoyerLienMotDePasse) {
        try {
          await AuthService(client: _supabase).demanderReinitialisation(
            email: emailNettoye,
          );
          return true;
        } catch (_) {
          // Le compte est créé ; l'envoi d'e-mail peut être limité par le rate-limit SMTP.
          return false;
        }
      }
      return false;
    } on FunctionException catch (e) {
      if (e.status == 404) {
        throw Exception(
          'La fonction serveur "create-user" n’est pas encore déployée sur Supabase.',
        );
      }
      final details = e.details;
      final msg = (details is Map && details['error'] != null)
          ? details['error'].toString()
          : (e.reasonPhrase ?? 'Erreur lors de la création du compte.');
      throw Exception(msg);
    }
  }
}
