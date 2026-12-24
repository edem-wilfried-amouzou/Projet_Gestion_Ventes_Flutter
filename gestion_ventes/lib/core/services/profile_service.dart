import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  ProfileService({SupabaseClient? client}) : _client = client;

  static const String bucketPhotosProfils = 'photos_profils';

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  Future<Map<String, dynamic>?> recupererProfil() async {
    final utilisateur = _supabase.auth.currentUser;

    if (utilisateur == null) {
      throw Exception('Aucun utilisateur connecté.');
    }

    final profil = await _supabase
        .from('profiles')
        .select('id, nom, telephone, photo, role, actif')
        .eq('id', utilisateur.id)
        .maybeSingle();

    if (profil == null) return null;

    return {
      ...profil,
      if (utilisateur.email != null) 'email': utilisateur.email,
    };
  }

  /// Met à jour uniquement les informations personnelles autorisées (nom, téléphone).
  Future<void> mettreAJourMonProfil({
    required String nom,
    String? telephone,
  }) async {
    final utilisateur = _supabase.auth.currentUser;
    if (utilisateur == null) {
      throw Exception('Aucun utilisateur connecté.');
    }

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
        .eq('id', utilisateur.id);
  }

  Future<String> televerserMaPhoto({
    required Uint8List bytes,
    required String extension,
    String? ancienChemin,
  }) async {
    final utilisateur = _supabase.auth.currentUser;
    if (utilisateur == null) {
      throw Exception('Aucun utilisateur connecté.');
    }

    return televerserPhotoPourUtilisateur(
      userId: utilisateur.id,
      bytes: bytes,
      extension: extension,
      ancienChemin: ancienChemin,
    );
  }

  /// Téléverse une photo dans `photos_profils`, met à jour `profiles.photo`
  /// et supprime l'ancienne photo si elle appartient bien à [userId].
  Future<String> televerserPhotoPourUtilisateur({
    required String userId,
    required Uint8List bytes,
    required String extension,
    String? ancienChemin,
  }) async {
    final ext = extension.toLowerCase().replaceAll('.', '');
    if (!const {'jpg', 'jpeg', 'png', 'webp'}.contains(ext)) {
      throw ArgumentError('Format d’image non supporté ($ext).');
    }

    final chemin = '$userId/avatar.$ext';
    final contentType = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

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

    final precedent = ancienChemin?.trim();
    if (precedent != null &&
        precedent.isNotEmpty &&
        precedent != chemin &&
        precedent.startsWith('$userId/')) {
      try {
        await _supabase.storage.from(bucketPhotosProfils).remove([precedent]);
      } catch (_) {
        // Ne pas bloquer la mise à jour si l'ancien fichier n'existe plus.
      }
    }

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
}
