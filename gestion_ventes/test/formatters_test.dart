import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/core/utils/formatters.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('affiche les montants en FCFA sans décimales', () {
    expect(formatFcfa(1500.0), '1500 FCFA');
    expect(formatFcfa(null), '0 FCFA');
  });

  test('traduit un code déjà utilisé', () {
    final erreur = PostgrestException(message: 'duplicate', code: '23505');
    expect(messageErreur(erreur), 'Ce code ou ce nom existe déjà.');
  });
}