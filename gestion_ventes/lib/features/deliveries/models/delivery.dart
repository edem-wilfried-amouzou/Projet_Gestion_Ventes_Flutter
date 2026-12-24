class Delivery {
  const Delivery({
    required this.id,
    required this.saleId,
    required this.adresse,
    required this.driverId,
    required this.frais,
    required this.statut,
    required this.montantEncaisse,
    required this.dateCreation,
    this.codeQrRemise,
    this.dateLivraison,
    this.saleNumero,
    this.saleTotal,
    this.customerName,
    this.customerPhone,
  });

  static const String statutEnAttente = 'en_attente';
  static const String statutAffectee = 'affectee';
  static const String statutPriseEnCharge = 'prise_en_charge';
  static const String statutEnCours = 'en_cours';
  static const String statutLivree = 'livree';
  static const String statutTerminee = 'terminee';
  static const String statutEchouee = 'echouee';

  final String id;
  final String saleId;
  final String adresse;
  final String driverId;
  final double frais;
  final String statut;
  final String? codeQrRemise;
  final double montantEncaisse;
  final DateTime dateCreation;
  final DateTime? dateLivraison;

  final String? saleNumero;
  final double? saleTotal;
  final String? customerName;
  final String? customerPhone;

  factory Delivery.fromMap(Map<String, dynamic> map) {
    final sale = map['sales'] is Map<String, dynamic>
        ? map['sales'] as Map<String, dynamic>
        : null;
    final customer = sale?['customers'] is Map<String, dynamic>
        ? sale!['customers'] as Map<String, dynamic>
        : null;

    return Delivery(
      id: map['id'].toString(),
      saleId: map['sale_id'].toString(),
      adresse: map['adresse'] as String? ?? '',
      driverId: map['driver_id'].toString(),
      frais: (map['frais'] as num?)?.toDouble() ?? 0,
      statut: map['statut'] as String? ?? statutEnAttente,
      codeQrRemise: map['code_qr_remise'] as String?,
      montantEncaisse: (map['montant_encaisse'] as num?)?.toDouble() ?? 0,
      dateCreation: DateTime.tryParse(map['date_creation']?.toString() ?? '') ??
          DateTime.now(),
      dateLivraison: map['date_livraison'] != null
          ? DateTime.tryParse(map['date_livraison'].toString())
          : null,
      saleNumero: sale?['numero'] as String?,
      saleTotal: (sale?['total'] as num?)?.toDouble(),
      customerName: customer?['nom'] as String?,
      customerPhone: customer?['telephone'] as String?,
    );
  }

  bool get estAFaire =>
      statut == statutEnAttente ||
      statut == statutAffectee ||
      statut == statutPriseEnCharge;

  bool get estEnCours => statut == statutEnCours;

  bool get estTerminee =>
      statut == statutLivree || statut == statutTerminee;

  bool get estEchouee => statut == statutEchouee;

  static String libelleStatut(String statut) {
    final normalise = statut.toLowerCase();
    if (normalise.startsWith(statutEchouee)) return 'Échouée';
    return switch (normalise) {
      statutEnAttente => 'En attente',
      statutAffectee => 'Affectée',
      statutPriseEnCharge => 'Prise en charge',
      statutEnCours => 'En cours',
      statutLivree || statutTerminee => 'Livrée',
      _ => statut,
    };
  }
}
