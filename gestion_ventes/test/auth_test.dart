import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/core/services/auth_service.dart';
import 'package:gestion_ventes/core/services/navigation_service.dart';
import 'package:gestion_ventes/core/services/role_service.dart';
import 'package:gestion_ventes/core/widgets/role_guard.dart';
import 'package:gestion_ventes/features/auth/pages/login_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/admin_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/gerant_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/livreur_dashboard_page.dart';
import 'package:gestion_ventes/features/dashboard/pages/vendeur_dashboard_page.dart';
import 'package:gestion_ventes/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AuthService.formaterErreurAuth', () {
    test('traduit les erreurs AuthException courantes en français', () {
      expect(
        AuthService.formaterErreurAuth(
          const AuthException('Invalid login credentials'),
        ),
        'Adresse e-mail ou mot de passe incorrect.',
      );
      expect(
        AuthService.formaterErreurAuth(
          const AuthException('Email not confirmed'),
        ),
        'Votre adresse e-mail n’est pas encore confirmée.',
      );
      expect(
        AuthService.formaterErreurAuth(
          const AuthException('For security purposes, rate limit reached'),
        ),
        'Trop de tentatives. Veuillez patienter quelques instants.',
      );
      expect(
        AuthService.formaterErreurAuth(TimeoutException('timeout')),
        'Délai d’attente dépassé. Vérifiez votre connexion internet.',
      );
      expect(
        AuthService.formaterErreurAuth(Exception('Compte désactivé')),
        'Compte désactivé',
      );
    });
  });

  group('RoleService et NavigationService', () {
    test('exclut administrateur des rôles attribuables librement', () {
      expect(RoleService.estRoleValide(RoleService.administrateur), isTrue);
      expect(
        RoleService.rolesPersonnelAttribuables,
        isNot(contains(RoleService.administrateur)),
      );
      expect(
        RoleService.rolesPersonnelAttribuables,
        containsAll([
          RoleService.gerant,
          RoleService.vendeur,
          RoleService.livreur,
        ]),
      );
    });

    test('associe chaque rôle au bon tableau de bord', () {
      expect(
        NavigationService.pageSelonRole(RoleService.administrateur),
        isA<AdminDashboardPage>(),
      );
      expect(
        NavigationService.pageSelonRole(RoleService.gerant),
        isA<GerantDashboardPage>(),
      );
      expect(
        NavigationService.pageSelonRole(RoleService.vendeur),
        isA<VendeurDashboardPage>(),
      );
      expect(
        NavigationService.pageSelonRole(RoleService.livreur),
        isA<LivreurDashboardPage>(),
      );
    });
  });

  group('RoleGuard', () {
    testWidgets('affiche le contenu si autorisé et bloque sinon', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RoleGuard(
            key: const ValueKey('allowed'),
            allowedRoles: const [RoleService.administrateur],
            checkAccess: () async => true,
            child: const Scaffold(body: Text('Contenu protégé')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Contenu protégé'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: RoleGuard(
            key: const ValueKey('denied'),
            allowedRoles: const [RoleService.administrateur],
            checkAccess: () async => false,
            child: const Scaffold(body: Text('Contenu protégé')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Contenu protégé'), findsNothing);
      expect(find.text('Accès non autorisé'), findsOneWidget);
    });
  });

  group('MyApp session signedOut', () {
    testWidgets('redirige vers LoginPage une seule fois sur signedOut', (
      WidgetTester tester,
    ) async {
      final controller = StreamController<AuthState>.broadcast();
      addTearDown(controller.close);

      await tester.pumpWidget(
        MyApp(
          authStateStream: controller.stream,
          home: const Scaffold(body: Text('Tableau de bord')),
        ),
      );

      expect(find.text('Tableau de bord'), findsOneWidget);

      controller.add(const AuthState(AuthChangeEvent.signedOut, null));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);

      // Un second événement signedOut alors qu'on est déjà sur LoginPage
      // ne doit pas provoquer de double navigation.
      controller.add(const AuthState(AuthChangeEvent.signedOut, null));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
