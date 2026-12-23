import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/core/widgets/logout_button.dart';
import 'package:gestion_ventes/features/dashboard/pages/admin_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/gerant_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/livreur_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/vendeur_dashboard_page.dart';

void main() {
  group('LogoutButton', () {
    testWidgets('demande confirmation avant de déconnecter', (
      WidgetTester tester,
    ) async {
      var signOutAppele = false;
      var loggedOutAppele = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [
                LogoutButton(
                  onSignOut: () async {
                    signOutAppele = true;
                  },
                  onLoggedOut: () {
                    loggedOutAppele = true;
                  },
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('Voulez-vous vraiment vous déconnecter ?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();

      expect(signOutAppele, isFalse);
      expect(loggedOutAppele, isFalse);

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Se déconnecter'));
      await tester.pumpAndSettle();

      expect(signOutAppele, isTrue);
      expect(loggedOutAppele, isTrue);
    });

    testWidgets('est présent sur les 4 tableaux de bord', (
      WidgetTester tester,
    ) async {
      for (final page in const [
        AdminDashboardPage(),
        GerantDashboardPage(),
        VendeurDashboardPage(),
        LivreurDashboardPage(),
      ]) {
        await tester.pumpWidget(MaterialApp(home: page));
        expect(find.byType(LogoutButton), findsOneWidget);
      }
    });
  });
}
