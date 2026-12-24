import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/tokens.dart';

/// Opens the camera and returns the first barcode it reads.
Future<String?> scanBarcode(BuildContext context) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute(builder: (_) => const BarcodeSheet()),
  );
}

class BarcodeSheet extends StatefulWidget {
  const BarcodeSheet({super.key});

  @override
  State<BarcodeSheet> createState() => _BarcodeSheetState();
}

class _BarcodeSheetState extends State<BarcodeSheet> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.qrCode,
    ],
  );

  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kPalette.ink,
      appBar: AppBar(
        backgroundColor: kPalette.ink,
        foregroundColor: kPalette.onAccent,
        title: const Text('سكان الباركود'),
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          Center(
            child: Container(
              width: 240,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: kPalette.onAccent, width: 2),
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Text(
              'وجّه الكاميرا على الباركود',
              textAlign: TextAlign.center,
              style: TextStyle(color: kPalette.onAccent, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
