import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/role_service.dart';

class UserManagementService {
  UserManagementService({SupabaseClient? client})
    : _supabase = client ?? Supabase.instance.client;

  static const String bucketPhotosProfils = 'photos_profils';

  final SupabaseClient _supabase;

  String? get utilisateurConnecteId => _supabase.auth.currentUser?.id;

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
        .eq('id', userId);
  }

  Future<void> changerRole({
    required String userId,
    required String nouveauRole,
  }) async {
    if (!RoleService.estRoleValide(nouveauRole)) {
      throw ArgumentError('Rôle utilisateur invalide.');
    }
    if (userId == utilisateurConnecteId) {
      throw StateError(
        'Vous ne pouvez pas modifier votre propre rôle.',
      );
    }

    await _supabase
        .from('profiles')
        .update({'role': nouveauRole})
        .eq('id', userId);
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
        .eq('id', userId);
  }

  Future<String> televerserPhotoProfil({
    required String userId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final ext = extension.toLowerCase().replaceAll('.', '');
    final chemin = '$userId/avatar.$ext';
    final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';

    await _supabase.storage.from(bucketPhotosProfils).uploadBinary(
          chemin,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: contentType,
          ),
        );

    await _supabase
        .from('profiles')
        .update({'photo': chemin})
        .eq('id', userId);

    return chemin;
  }

  Future<String?> obtenirUrlPhotoSignee(String? photoPath) async {
    if (photoPath == null || photoPath.trim().isEmpty) return null;
    if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
      return photoPath;
    }

    return await _supabase.storage
        .from(bucketPhotosProfils)
        .createSignedUrl(photoPath, 3600);
  }

  Future<void> creerUtilisateur({
    required String email,
    required String password,
    required String nom,
    String? telephone,
    required String role,
  }) async {
    final emailNettoye = email.trim();
    final nomNettoye = nom.trim();

    if (emailNettoye.isEmpty || !emailNettoye.contains('@')) {
      throw ArgumentError('Adresse e-mail invalide.');
    }
    if (password.length < 6) {
      throw ArgumentError(
        'Le mot de passe doit contenir au moins 6 caractères.',
      );
    }
    if (nomNettoye.isEmpty) {
      throw ArgumentError('Le nom est obligatoire.');
    }
    if (!RoleService.estRoleValide(role)) {
      throw ArgumentError('Rôle utilisateur invalide.');
    }

    try {
      final res = await _supabase.functions.invoke(
        'create-user',
        body: {
          'email': emailNettoye,
          'password': password,
          'nom': nomNettoye,
          'telephone': telephone?.trim(),
          'role': role,
        },
      );

      if (res.status >= 400) {
        final data = res.data;
        final msg = (data is Map && data['error'] != null)
            ? data['error'].toString()
            : 'Erreur serveur (${res.status}).';
        throw Exception(msg);
      }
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
