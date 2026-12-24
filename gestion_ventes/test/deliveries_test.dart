import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/features/dashboard/pages/livreur_dashboard_page.dart';
import 'package:gestion_ventes/features/deliveries/controllers/delivery_controller.dart';
import 'package:gestion_ventes/features/deliveries/models/delivery.dart';
import 'package:gestion_ventes/features/deliveries/models/delivery_event.dart';
import 'package:gestion_ventes/features/deliveries/services/delivery_service.dart';

class _FakeDeliveryService extends DeliveryService {
  _FakeDeliveryService({
    required this.currentDriverId,
    required this.items,
  });

  final String currentDriverId;
  final List<Delivery> items;
  final List<DeliveryEvent> events = [];

  @override
  String? get utilisateurConnecteId => currentDriverId;

  @override
  Future<List<Delivery>> listerMesLivraisons() async {
    return items.where((d) => d.driverId == currentDriverId).toList();
  }

  @override
  Future<List<DeliveryEvent>> listerEvenements(String deliveryId) async {
    return events.where((e) => e.deliveryId == deliveryId).toList();
  }

  @override
  Future<List<String>> listerPreuvesSignees(String deliveryId) async => [];

  @override
  Future<void> mettreAJourStatut({
    required Delivery delivery,
    required String nouveauStatut,
    String? motif,
    double? montantEncaisse,
  }) async {
    if (delivery.driverId != currentDriverId) {
      throw StateError(
        'Vous ne pouvez pas modifier la livraison d’un autre livreur.',
      );
    }

    final index = items.indexWhere((d) => d.id == delivery.id);
    if (index != -1) {
      items[index] = Delivery(
        id: delivery.id,
        saleId: delivery.saleId,
        adresse: delivery.adresse,
        driverId: delivery.driverId,
        frais: delivery.frais,
        statut: nouveauStatut,
        montantEncaisse: delivery.montantEncaisse,
        dateCreation: delivery.dateCreation,
        saleNumero: delivery.saleNumero,
        saleTotal: delivery.saleTotal,
        customerName: delivery.customerName,
        customerPhone: delivery.customerPhone,
      );
    }
    events.add(
      DeliveryEvent(
        id: 'ev-${events.length + 1}',
        deliveryId: delivery.id,
        ancienStatut: delivery.statut,
        nouveauStatut: nouveauStatut,
        authorId: currentDriverId,
        date: DateTime.now(),
      ),
    );
  }
}

void main() {
  final sampleDeliveries = [
    Delivery(
      id: 'd1',
      saleId: 's1',
      adresse: 'Rue 10, Dakar',
      driverId: 'driver-1',
      frais: 1500,
      statut: Delivery.statutAffectee,
      montantEncaisse: 0,
      dateCreation: DateTime(2026, 12, 1),
      saleNumero: 'V-001',
      saleTotal: 15000,
      customerName: 'Awa Diop',
      customerPhone: '770000001',
    ),
    Delivery(
      id: 'd2',
      saleId: 's2',
      adresse: 'Plateau, Dakar',
      driverId: 'driver-1',
      frais: 2000,
      statut: Delivery.statutEnCours,
      montantEncaisse: 0,
      dateCreation: DateTime(2026, 12, 2),
      saleNumero: 'V-002',
      saleTotal: 25000,
      customerName: 'Moussa Fall',
    ),
    Delivery(
      id: 'd3',
      saleId: 's3',
      adresse: 'Mermoz, Dakar',
      driverId: 'driver-2',
      frais: 1000,
      statut: Delivery.statutAffectee,
      montantEncaisse: 0,
      dateCreation: DateTime(2026, 12, 3),
      saleNumero: 'V-003',
    ),
  ];

  group('DeliveryController & isolation livreurs', () {
    test('charge uniquement les livraisons du livreur connecté', () async {
      final service = _FakeDeliveryService(
        currentDriverId: 'driver-1',
        items: List<Delivery>.from(sampleDeliveries),
      );
      final controller = DeliveryController(service: service);

      await controller.chargerLivraisons();

      expect(controller.livraisons.length, 2);
      expect(controller.nombreAFaire, 1);
      expect(controller.nombreEnCours, 1);
      expect(controller.nombreTerminees, 0);
      expect(controller.nombreEchouees, 0);
    });

    test('refuse la modification de la livraison d’un autre livreur', () async {
      final service = _FakeDeliveryService(
        currentDriverId: 'driver-1',
        items: List<Delivery>.from(sampleDeliveries),
      );

      await expectLater(
        service.mettreAJourStatut(
          delivery: sampleDeliveries[2], // appartient à driver-2
          nouveauStatut: Delivery.statutEnCours,
        ),
        throwsStateError,
      );
    });
  });

  group('LivreurDashboardPage', () {
    testWidgets(
      'affiche les compteurs et permet de prendre en charge une livraison',
      (WidgetTester tester) async {
        final service = _FakeDeliveryService(
          currentDriverId: 'driver-1',
          items: List<Delivery>.from(sampleDeliveries),
        );
        final controller = DeliveryController(service: service);

        await tester.pumpWidget(
          MaterialApp(
            home: LivreurDashboardPage(controller: controller),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('À effectuer'), findsOneWidget);
        expect(find.text('En cours'), findsOneWidget);
        expect(find.text('Terminées'), findsOneWidget);
        expect(find.text('Échouées'), findsOneWidget);

        await tester.tap(find.text('À effectuer'));
        await tester.pumpAndSettle();

        expect(find.text('Commande V-001'), findsOneWidget);
        expect(find.text('Commande V-003'), findsNothing);

        await tester.tap(find.text('Commande V-001'));
        await tester.pumpAndSettle();

        expect(find.text('Prendre en charge'), findsOneWidget);
        await tester.tap(find.text('Prendre en charge'));
        await tester.pumpAndSettle();

        expect(find.text('Statut : Prise en charge'), findsOneWidget);
      },
    );
  });
}
