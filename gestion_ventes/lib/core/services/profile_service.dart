
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final SupabaseClient _supabase = Supabase.instance.client;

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

    return profil;
  }
}
