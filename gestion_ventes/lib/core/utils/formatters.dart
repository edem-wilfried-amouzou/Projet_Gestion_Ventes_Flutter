import 'package:supabase_flutter/supabase_flutter.dart';

/// Montant entier en FCFA, sans décimales.
String montantEntier(Object? valeur) {
  final nombre = valeur is num ? valeur : num.tryParse('${valeur ?? ''}');
  return (nombre ?? 0).round().toString();
}

String formatFcfa(Object? valeur) => '${montantEntier(valeur)} FCFA';

/// Transforme une erreur technique en message compréhensible.
String messageErreur(Object erreur) {
  if (erreur is ArgumentError) return '${erreur.message}';
  if (erreur is PostgrestException) {
    switch (erreur.code) {
      case '23505':
        return 'Ce code ou ce nom existe déjà.';
      case '23514':
        return 'Le stock ne peut pas devenir négatif.';
      case '42501':
        return 'Vous n’avez pas le droit d’effectuer cette action.';
      case 'P0002':
        return 'Produit introuvable.';
    }
  }
  if (erreur is StorageException) {
    return 'Impossible d’envoyer ou de lire l’image.';
  }
  final texte = erreur.toString();
  if (texte.contains('SocketException') ||
      texte.contains('ClientException') ||
      texte.contains('Failed host lookup')) {
    return 'Pas de connexion Internet. Réessayez.';
  }
  return 'Une erreur est survenue. Réessayez.';
}