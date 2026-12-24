import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/core/services/role_service.dart';
import 'package:gestion_ventes/core/widgets/profile_button.dart';
import 'package:gestion_ventes/features/dashboard/pages/admin_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/gerant_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/livreur_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/vendeur_dashboard_page.dart';
import 'package:gestion_ventes/features/profile/pages/profile_page.dart';

void main() {
  group('ProfilePage', () {
    testWidgets(
      'affiche les informations du profil sans permettre de modifier le rôle',
      (WidgetTester tester) async {
        String? updatedNom;
        String? updatedTel;
        var passwordChangeTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            home: ProfilePage(
              loadProfile: () async => {
                'id': 'u-1',
                'nom': 'Jean Vendeur',
                'telephone': '0601020304',
                'email': 'jean@exemple.com',
                'role': RoleService.vendeur,
                'actif': true,
                'photo': null,
              },
              onUpdateProfile: ({required nom, telephone}) async {
                updatedNom = nom;
                updatedTel = telephone;
              },
              onChangePassword: () {
                passwordChangeTapped = true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mon profil'), findsOneWidget);
        expect(find.text('Vendeur'), findsOneWidget);
        expect(find.text('jean@exemple.com'), findsOneWidget);
        expect(find.text('Jean Vendeur'), findsOneWidget);
        expect(find.text('0601020304'), findsOneWidget);
        expect(find.byType(DropdownButtonFormField<String>), findsNothing);
        expect(find.byType(SwitchListTile), findsNothing);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nom complet *'),
          'Jean Modifié',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Téléphone'),
          '0699887766',
        );
        await tester.tap(find.text('Enregistrer les modifications'));
        await tester.pumpAndSettle();

        expect(updatedNom, 'Jean Modifié');
        expect(updatedTel, '0699887766');

        // Attendre la fermeture du SnackBar avant de cliquer en bas de l'écran.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Modifier mon mot de passe'));
        await tester.tap(find.text('Modifier mon mot de passe'));
        await tester.pump();
        expect(passwordChangeTapped, isTrue);
      },
    );
  });

  group('ProfileButton sur les 4 tableaux de bord', () {
    testWidgets('est présent sur tous les espaces', (
      WidgetTester tester,
    ) async {
      for (final page in const [
        AdminDashboardPage(),
        GerantDashboardPage(),
        VendeurDashboardPage(),
        LivreurDashboardPage(),
      ]) {
        await tester.pumpWidget(MaterialApp(home: page));
        expect(find.byType(ProfileButton), findsOneWidget);
      }
    });
  });
}
