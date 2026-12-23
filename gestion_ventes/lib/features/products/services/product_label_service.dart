import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ProductLabelService {
  static const _labelFormat = PdfPageFormat(
    80 * PdfPageFormat.mm,
    100 * PdfPageFormat.mm,
  );

  Future<Uint8List> creerEtiquettePdf({
    required String code,
    required String nom,
  }) async {
    final fontData = await rootBundle.load(
      'assets/fonts/AdwaitaSans-Regular.ttf',
    );
    final font = pw.Font.ttf(fontData);
    final document = pw.Document();
    document.addPage(
      pw.Page(
        pageFormat: _labelFormat,
        margin: pw.EdgeInsets.all(5 * PdfPageFormat.mm),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: font,
          italic: font,
          boldItalic: font,
        ),
        build: (_) => pw.Center(
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                nom,
                textAlign: pw.TextAlign.center,
                maxLines: 2,
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4 * PdfPageFormat.mm),
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: code,
                width: 52 * PdfPageFormat.mm,
                height: 52 * PdfPageFormat.mm,
                drawText: false,
              ),
              pw.SizedBox(height: 3 * PdfPageFormat.mm),
              pw.Text(code, textAlign: pw.TextAlign.center),
            ],
          ),
        ),
      ),
    );
    return document.save();
  }

  Future<bool> imprimerEtiquette({
    required String code,
    required String nom,
  }) async {
    final pdf = await creerEtiquettePdf(code: code, nom: nom);
    return Printing.layoutPdf(
      name: 'etiquette-$code.pdf',
      onLayout: (_) async => pdf,
    );
  }
}