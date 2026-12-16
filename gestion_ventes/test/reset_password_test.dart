import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/features/auth/pages/reset_password_page.dart';
import 'package:gestion_ventes/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Session _creerSessionTest() {
  return Session(
    accessToken: 'test-access-token',
    tokenType: 'bearer',
    user: User(
      id: 'user-123',
      appMetadata: const {},
      userMetadata: const {},
      aud: 'authenticated',
      createdAt: DateTime.now().toIso8601String(),
    ),
  );
}

void main() {
  group('ResetPasswordPage', () {
    testWidgets('valide les champs vides et la longueur minimale', (
      WidgetTester tester,
    ) async {
      var updateAppele = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ResetPasswordPage(
            hasValidSession: () => true,
            onUpdatePassword: (_) async {
              updateAppele = true;
            },
          ),
        ),
      );

      await tester.tap(find.text('Modifier mon mot de passe'));
      await tester.pump();

      expect(
        find.text('Veuillez saisir un nouveau mot de passe.'),
        findsOneWidget,
      );
      expect(
        find.text('Veuillez confirmer votre mot de passe.'),
        findsOneWidget,
      );
      expect(updateAppele, isFalse);

      await tester.enterText(find.byType(TextFormField).at(0), '12345');
      await tester.enterText(find.byType(TextFormField).at(1), '12345');
      await tester.tap(find.text('Modifier mon mot de passe'));
      await tester.pump();

      expect(
        find.text('Le mot de passe doit contenir au moins 6 caractères.'),
        findsOneWidget,
      );
      expect(updateAppele, isFalse);
    });

    testWidgets('refuse lorsque la confirmation est différente', (
      WidgetTester tester,
    ) async {
      var updateAppele = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ResetPasswordPage(
            hasValidSession: () => true,
            onUpdatePassword: (_) async {
              updateAppele = true;
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'secret123');
      await tester.enterText(find.byType(TextFormField).at(1), 'autre456');
      await tester.tap(find.text('Modifier mon mot de passe'));
      await tester.pump();

      expect(
        find.text('Les deux mots de passe ne correspondent pas.'),
        findsOneWidget,
      );
      expect(updateAppele, isFalse);
    });

    testWidgets('bloque la soumission si la session est absente ou expirée', (
      WidgetTester tester,
    ) async {
      var updateAppele = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ResetPasswordPage(
            hasValidSession: () => false,
            onUpdatePassword: (_) async {
              updateAppele = true;
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'nouveau123');
      await tester.enterText(find.byType(TextFormField).at(1), 'nouveau123');
      await tester.tap(find.text('Modifier mon mot de passe'));
      await tester.pump();

      expect(
        find.text(
          'Session de récupération invalide ou expirée. '
          'Veuillez demander un nouveau lien.',
        ),
        findsOneWidget,
      );
      expect(updateAppele, isFalse);
    });

    testWidgets('met à jour le mot de passe, termine la session et redirige', (
      WidgetTester tester,
    ) async {
      String? motDePasseRecu;
      var signOutAppele = false;
      var completeAppele = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ResetPasswordPage(
            isRecoveryFlow: true,
            hasValidSession: () => true,
            onUpdatePassword: (pwd) async {
              motDePasseRecu = pwd;
            },
            onSignOut: () async {
              signOutAppele = true;
            },
            onRecoveryComplete: () {
              completeAppele = true;
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'NouveauMotDePasse!');
      await tester.enterText(find.byType(TextFormField).at(1), 'NouveauMotDePasse!');
      await tester.tap(find.text('Modifier mon mot de passe'));
      await tester.pumpAndSettle();

      expect(motDePasseRecu, 'NouveauMotDePasse!');
      expect(signOutAppele, isTrue);
      expect(completeAppele, isTrue);
      expect(
        find.text(
          'Mot de passe modifié avec succès. Vous pouvez maintenant vous connecter.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('affiche une erreur compréhensible si Supabase rejette le lien', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResetPasswordPage(
            hasValidSession: () => true,
            onUpdatePassword: (_) async {
              throw const AuthException('Email link is invalid or has expired');
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'NouveauMotDePasse!');
      await tester.enterText(find.byType(TextFormField).at(1), 'NouveauMotDePasse!');
      await tester.tap(find.text('Modifier mon mot de passe'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Votre lien de récupération est invalide ou a expiré. '
          'Veuillez demander un nouveau lien.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Navigation centralisée MyApp', () {
    testWidgets('ouvre ResetPasswordPage une seule fois sur passwordRecovery', (
      WidgetTester tester,
    ) async {
      final controller = StreamController<AuthState>.broadcast();
      addTearDown(controller.close);

      await tester.pumpWidget(
        MyApp(
          authStateStream: controller.stream,
          home: const Scaffold(body: Text('Accueil Connexion')),
        ),
      );

      expect(find.text('Accueil Connexion'), findsOneWidget);
      expect(find.byType(ResetPasswordPage), findsNothing);

      final session = _creerSessionTest();
      controller.add(AuthState(AuthChangeEvent.passwordRecovery, session));
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordPage), findsOneWidget);

      // Un second événement rapproché ne doit pas ouvrir une deuxième page.
      controller.add(AuthState(AuthChangeEvent.passwordRecovery, session));
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordPage), findsOneWidget);
    });

    testWidgets('affiche un message si le lien de récupération est expiré', (
      WidgetTester tester,
    ) async {
      final controller = StreamController<AuthState>.broadcast();
      addTearDown(controller.close);

      await tester.pumpWidget(
        MyApp(
          authStateStream: controller.stream,
          home: const Scaffold(body: Text('Accueil Connexion')),
        ),
      );

      controller.addError(
        const AuthException('Email link is invalid or has expired'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordPage), findsNothing);
      expect(
        find.text(
          'Le lien de réinitialisation est invalide ou a expiré. '
          'Veuillez en demander un nouveau.',
        ),
        findsOneWidget,
      );
    });
  });
}
