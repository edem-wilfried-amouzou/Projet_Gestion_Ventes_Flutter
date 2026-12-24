
class RoleService {
  static const String administrateur = 'administrateur';
  static const String gerant = 'gerant';
  static const String vendeur = 'vendeur';
  static const String livreur = 'livreur';

  /// Rôles pouvant être attribués librement lors de la création ou modification.
  static const List<String> rolesPersonnelAttribuables = [
    gerant,
    vendeur,
    livreur,
  ];

  static bool estRoleValide(String? role) {
    return [
      administrateur,
      gerant,
      vendeur,
      livreur,
    ].contains(role);
  }

  static String nomRole(String role) {
    switch (role) {
      case administrateur:
        return 'Administrateur';
      case gerant:
        return 'Gérant';
      case vendeur:
        return 'Vendeur';
      case livreur:
        return 'Livreur';
      default:
        return 'Rôle inconnu';
    }
  }
}
