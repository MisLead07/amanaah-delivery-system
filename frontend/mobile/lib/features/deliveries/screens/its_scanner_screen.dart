import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ItsScannerScreen extends StatefulWidget {
  const ItsScannerScreen({super.key});

  @override
  State<ItsScannerScreen> createState() => _ItsScannerScreenState();
}

class _ItsScannerScreenState extends State<ItsScannerScreen> {
  bool scanned = false;

  void onDetect(BarcodeCapture capture) {
    if (scanned) return;

    for (final barcode in capture.barcodes) {
      if (barcode.format == BarcodeFormat.qrCode) continue;

      final value = barcode.rawValue?.trim();

      if (value != null && value.isNotEmpty) {
        scanned = true;
        Navigator.pop(context, value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan ITS Card')),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Position the barcode on the recipient ITS card inside the scanning area.',
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(child: MobileScanner(onDetect: onDetect)),
          const Padding(padding: EdgeInsets.all(20), child: Text('Scanning recipient ITS barcode...')),
        ],
      ),
    );
  }
}
