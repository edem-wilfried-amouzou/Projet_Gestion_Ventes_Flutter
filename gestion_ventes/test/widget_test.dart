import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('MyApp affiche la page initiale sans erreur', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MyApp(
        authStateStream: Stream<AuthState>.empty(),
        home: Scaffold(body: Text('Gestion des ventes')),
      ),
    );

    expect(find.text('Gestion des ventes'), findsOneWidget);
  });
}
