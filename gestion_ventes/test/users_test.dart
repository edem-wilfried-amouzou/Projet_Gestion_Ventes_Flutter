import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/core/services/role_service.dart';
import 'package:gestion_ventes/features/users/pages/create_user_page.dart';
import 'package:gestion_ventes/features/users/pages/user_detail_page.dart';
import 'package:gestion_ventes/features/users/pages/users_list_page.dart';
import 'package:gestion_ventes/features/users/services/user_management_service.dart';

void main() {
  final sampleUsers = [
    {
      'id': '1',
      'nom': 'Alice Admin',
      'telephone': '0600000001',
      'role': RoleService.administrateur,
      'actif': true,
    },
    {
      'id': '2',
      'nom': 'Bob Vendeur',
      'telephone': '0600000002',
      'role': RoleService.vendeur,
      'actif': true,
    },
    {
      'id': '3',
      'nom': 'Claire Livreur',
      'telephone': '0600000003',
      'role': RoleService.livreur,
      'actif': false,
    },
  ];

  group('UserManagementService.filtrerUtilisateurs', () {
    test('filtre par nom, téléphone, rôle et statut actif', () {
      expect(
        UserManagementService.filtrerUtilisateurs(sampleUsers, 'alice').length,
        1,
      );
      expect(
        UserManagementService.filtrerUtilisateurs(sampleUsers, '000002').length,
        1,
      );
      expect(
        UserManagementService.filtrerUtilisateurs(
          sampleUsers,
          '',
          roleFiltre: RoleService.vendeur,
        ).length,
        1,
      );
      expect(
        UserManagementService.filtrerUtilisateurs(
          sampleUsers,
          '',
          actifFiltre: false,
        ).length,
        1,
      );
    });
  });

  group('UsersListPage', () {
    testWidgets('affiche la liste et filtre avec la barre de recherche', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: UsersListPage(
            loadUsers: () async => sampleUsers,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Alice Admin'), findsOneWidget);
      expect(find.text('Bob Vendeur'), findsOneWidget);
      expect(find.text('Claire Livreur'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Bob');
      await tester.pump();

      expect(find.text('Bob Vendeur'), findsOneWidget);
      expect(find.text('Alice Admin'), findsNothing);
    });
  });

  group('CreateUserPage', () {
    testWidgets('valide les champs obligatoires et crée un utilisateur', (
      WidgetTester tester,
    ) async {
      String? createdEmail;
      String? createdRole;

      await tester.pumpWidget(
        MaterialApp(
          home: CreateUserPage(
            onCreateUser: ({
              required email,
              required password,
              required nom,
              telephone,
              required role,
            }) async {
              createdEmail = email;
              createdRole = role;
            },
          ),
        ),
      );

      await tester.tap(find.text('Créer le compte'));
      await tester.pump();

      expect(find.text('Prénom requis.'), findsOneWidget);
      expect(find.text('Nom requis.'), findsOneWidget);
      expect(find.text('Veuillez saisir une adresse e-mail.'), findsOneWidget);
      expect(createdEmail, isNull);

      await tester.enterText(find.byType(TextFormField).at(0), 'Paul');
      await tester.enterText(find.byType(TextFormField).at(1), 'Gérant');
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'paul@exemple.com',
      );
      await tester.enterText(find.byType(TextFormField).at(3), '0611223344');

      await tester.ensureVisible(find.text('Créer le compte'));
      await tester.tap(find.text('Créer le compte'));
      await tester.pumpAndSettle();

      expect(createdEmail, 'paul@exemple.com');
      expect(createdRole, RoleService.vendeur);
    });

    testWidgets(
      'ne propose pas le rôle administrateur et affiche le statut actif',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: CreateUserPage(),
          ),
        );

        expect(find.text('Compte actif'), findsOneWidget);

        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();

        expect(find.text('Administrateur'), findsNothing);
        expect(find.text('Gérant'), findsOneWidget);
        expect(find.text('Vendeur').last, findsOneWidget);
        expect(find.text('Livreur'), findsOneWidget);
      },
    );
  });

  group('UserDetailPage DropdownButton rôles', () {
    for (final roleBrut in const [
      'livreur',
      'livreure',
      null,
      'role_inconnu',
    ]) {
      testWidgets('gère role=$roleBrut sans crash', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: UserDetailPage(
              utilisateur: {
                'id': 'u-test',
                'nom': 'Test Livreur',
                'telephone': '0600000000',
                'role': roleBrut,
                'actif': true,
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byType(DropdownButton<String>),
        );
        await tester.tap(find.byType(DropdownButton<String>));
        await tester.pumpAndSettle();

        expect(find.text('Gérant').last, findsOneWidget);
        expect(find.text('Vendeur').last, findsOneWidget);
        expect(find.text('Livreur').last, findsOneWidget);
      });
    }

    testWidgets('permet de désactiver et réactiver un compte utilisateur', (
      WidgetTester tester,
    ) async {
      bool? statutEnvoye;

      await tester.pumpWidget(
        MaterialApp(
          home: UserDetailPage(
            utilisateur: const {
              'id': 'u-desac',
              'nom': 'Vendeur Test',
              'telephone': '0600000000',
              'role': RoleService.vendeur,
              'actif': true,
            },
            onToggleActive: (actif) async {
              statutEnvoye = actif;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(find.text('Désactiver le compte'), findsOneWidget);
      await tester.tap(find.text('Confirmer'));
      await tester.pumpAndSettle();

      expect(statutEnvoye, isFalse);
      expect(find.text('Compte désactivé.'), findsOneWidget);
      expect(find.text('Accès bloqué'), findsOneWidget);
    });
  });
}
