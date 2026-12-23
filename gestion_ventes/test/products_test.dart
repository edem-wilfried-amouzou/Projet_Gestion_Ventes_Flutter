import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/features/products/pages/product_form_page.dart';
import 'package:gestion_ventes/features/products/pages/products_list_page.dart';
import 'package:gestion_ventes/features/products/services/product_service.dart';

void main() {
  final sampleCategories = [
    {'id': 1, 'nom': 'Boissons'},
    {'id': 2, 'nom': 'Alimentation'},
  ];

  final sampleProducts = [
    {
      'id': 10,
      'code': 'BOI-01',
      'nom': 'Jus d’orange',
      'category_id': 1,
      'categories': {'id': 1, 'nom': 'Boissons'},
      'prix_vente': 1500,
      'prix_achat': 1000,
      'stock': 20,
      'seuil_alerte': 5,
      'actif': true,
    },
    {
      'id': 11,
      'code': 'ALI-02',
      'nom': 'Riz Parfumé 5kg',
      'category_id': 2,
      'categories': {'id': 2, 'nom': 'Alimentation'},
      'prix_vente': 4500,
      'prix_achat': 3800,
      'stock': 3,
      'seuil_alerte': 5,
      'actif': true,
    },
  ];

  group('ProductService.filtrerProduits', () {
    test('filtre par nom, code, catégorie et stock faible', () {
      expect(
        ProductService.filtrerProduits(sampleProducts, 'orange').length,
        1,
      );
      expect(
        ProductService.filtrerProduits(sampleProducts, 'ALI-02').length,
        1,
      );
      expect(
        ProductService.filtrerProduits(
          sampleProducts,
          '',
          categoryId: 1,
        ).length,
        1,
      );
      expect(
        ProductService.filtrerProduits(
          sampleProducts,
          '',
          stockFaibleUniquement: true,
        ).length,
        1,
      );
    });
  });

  group('ProductsListPage', () {
    testWidgets('affiche les produits et masque le bouton ajout en lecture seule', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ProductsListPage(
            lectureSeule: true,
            loadProducts: () async => sampleProducts,
            loadCategories: () async => sampleCategories,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Jus d’orange'), findsOneWidget);
      expect(find.text('Riz Parfumé 5kg'), findsOneWidget);
      expect(find.text('Nouveau produit'), findsNothing);
    });
  });

  group('ProductFormPage', () {
    testWidgets('remplit le code produit depuis le scanner', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ProductFormPage(
            loadCategories: () async => sampleCategories,
            scanProductCode: (_) async => '3012345678900',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Scanner le code produit'));
      await tester.pumpAndSettle();

      expect(find.text('3012345678900'), findsOneWidget);
    });

    testWidgets('génère un identifiant interne pour le QR du produit', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ProductFormPage(
            loadCategories: () async => sampleCategories,
            generateInternalCode: () => 'PRD-TEST-001',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Générer un code QR interne'));
      await tester.pump();

      final codeField = tester.widget<TextFormField>(
        find.byType(TextFormField).first,
      );
      expect(codeField.controller!.text, 'PRD-TEST-001');
    });

    testWidgets('valide les champs obligatoires et enregistre un produit', (
      WidgetTester tester,
    ) async {
      Map<String, dynamic>? savedPayload;

      await tester.pumpWidget(
        MaterialApp(
          home: ProductFormPage(
            loadCategories: () async => sampleCategories,
            onSaveProduct: (payload) async {
              savedPayload = payload;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Créer le produit'));
      await tester.tap(find.text('Créer le produit'));
      await tester.pump();

      expect(find.text('Le code produit est obligatoire.'), findsOneWidget);
      expect(find.text('Le nom du produit est obligatoire.'), findsOneWidget);
      expect(savedPayload, isNull);

      await tester.enterText(find.byType(TextFormField).at(0), 'BOI-99');
      await tester.enterText(find.byType(TextFormField).at(1), 'Eau Minérale');
      await tester.enterText(find.byType(TextFormField).at(2), '500');
      await tester.enterText(find.byType(TextFormField).at(3), '300');
      await tester.enterText(find.byType(TextFormField).at(4), '50');
      await tester.enterText(find.byType(TextFormField).at(5), '10');

      await tester.ensureVisible(find.text('Créer le produit'));
      await tester.tap(find.text('Créer le produit'));
      await tester.pumpAndSettle();

      expect(savedPayload, isNotNull);
      expect(savedPayload!['code'], 'BOI-99');
      expect(savedPayload!['nom'], 'Eau Minérale');
      expect(savedPayload!['prix_vente'], 500);
      expect(savedPayload!['stock'], 50);
    });
  });
}
