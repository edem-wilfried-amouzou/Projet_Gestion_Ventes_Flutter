import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ventes/features/products/services/product_label_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('génère un PDF non vide avec l’étiquette QR du produit', () async {
    final pdf = await ProductLabelService().creerEtiquettePdf(
      code: 'PRD-TEST-001',
      nom: 'Café Édition',
    );

    expect(utf8.decode(pdf.take(4).toList()), '%PDF');
    expect(pdf.length, greaterThan(500));
  });
}