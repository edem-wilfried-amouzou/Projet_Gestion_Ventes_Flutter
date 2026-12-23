import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ProductCodeScannerPage extends StatefulWidget {
  const ProductCodeScannerPage({super.key});

  @override
  State<ProductCodeScannerPage> createState() => _ProductCodeScannerPageState();
}

class _ProductCodeScannerPageState extends State<ProductCodeScannerPage> {
  late final MobileScannerController _controller;
  bool _codeRetourne = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.code128,
        BarcodeFormat.qrCode,
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _traiterScan(BarcodeCapture capture) {
    if (_codeRetourne) return;

    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue?.trim();
      if (code == null || code.isEmpty) continue;

      _codeRetourne = true;
      Navigator.of(context).pop(code);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner un code produit'),
        actions: [
          IconButton(
            tooltip: 'Changer de caméra',
            onPressed: () => _controller.switchCamera(),
            icon: const Icon(Icons.cameraswitch_outlined),
          ),
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              final allume = state.torchState == TorchState.on;
              return IconButton(
                tooltip: allume ? 'Éteindre le flash' : 'Allumer le flash',
                onPressed: () => _controller.toggleTorch(),
                icon: Icon(allume ? Icons.flash_on : Icons.flash_off),
              );
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _traiterScan,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'La caméra ne peut pas démarrer. Vérifiez son autorisation puis réessayez.\n${error.errorCode.name}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: Colors.black87,
              child: const Text(
                'Placez le code-barres ou le QR code dans le cadre de la caméra.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}