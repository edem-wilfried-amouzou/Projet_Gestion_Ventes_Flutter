class DeliveryEvent {
  const DeliveryEvent({
    required this.id,
    required this.deliveryId,
    required this.nouveauStatut,
    required this.authorId,
    required this.date,
    this.ancienStatut,
  });

  final String id;
  final String deliveryId;
  final String? ancienStatut;
  final String nouveauStatut;
  final String authorId;
  final DateTime date;

  factory DeliveryEvent.fromMap(Map<String, dynamic> map) {
    return DeliveryEvent(
      id: map['id'].toString(),
      deliveryId: map['delivery_id'].toString(),
      ancienStatut: map['ancien_statut'] as String?,
      nouveauStatut: map['nouveau_statut'] as String? ?? '',
      authorId: map['author_id'].toString(),
      date: DateTime.tryParse(map['date']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
