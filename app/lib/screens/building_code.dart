import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

const _prefix = 'echo-guide:building:';

String? parseBuildingCode(String value, {bool scanned = false}) {
  final text = value.trim();
  if (scanned && !text.startsWith(_prefix)) return null;
  final code =
      (text.startsWith(_prefix) ? text.substring(_prefix.length) : text)
          .toUpperCase();
  return RegExp(r'^[A-F0-9]{10}$').hasMatch(code) ? code : null;
}

class BuildingPoster extends StatelessWidget {
  final String name, code;
  const BuildingPoster({super.key, required this.name, required this.code});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Visitor code')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
        Text(name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 16),
        Center(
            child: QrImageView(
                data: '$_prefix$code',
                size: 250,
                padding: const EdgeInsets.all(24),
                backgroundColor: Colors.white,
                semanticsLabel: 'Building QR code for $name')),
        const SizedBox(height: 12),
        Center(
            child: SelectableText(code,
                style: Theme.of(context).textTheme.headlineSmall)),
        const SizedBox(height: 24),
        const Text(
            'In Echo Guide, choose a building and scan the QR code or type the code above.'),
        const SizedBox(height: 12),
        const Text(
            'Only listed floors appear. List at least one floor before sharing this code.'),
      ])));
}

class BuildingReader extends StatefulWidget {
  const BuildingReader({super.key});
  @override
  State<BuildingReader> createState() => _BuildingReaderState();
}

class _BuildingReaderState extends State<BuildingReader> {
  final input = TextEditingController();
  bool camera = false, done = false;
  String? error;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void submit(String value, {bool scanned = false}) {
    if (done || !mounted) return;
    final code = parseBuildingCode(value, scanned: scanned);
    if (code == null) {
      if (!scanned || error == null)
        setState(() => error = scanned
            ? 'This is not an Echo Guide code.'
            : 'Enter the 10 characters printed below the QR code.');
      return;
    }
    done = true;
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Building code')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
        if (camera)
          SizedBox(
              height: 260,
              child: MobileScanner(
                  errorBuilder: (_, error) => const Center(
                      child: Text(
                          'Camera unavailable. Enter the building code below.')),
                  onDetect: (capture) {
                    for (final barcode in capture.barcodes) {
                      if (barcode.format == BarcodeFormat.qrCode &&
                          barcode.rawValue != null)
                        submit(barcode.rawValue!, scanned: true);
                    }
                  }))
        else
          FilledButton.icon(
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: () => setState(() => camera = true),
              label: const Text('Scan QR code')),
        const SizedBox(height: 24),
        TextField(
            controller: input,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: submit,
            decoration: const InputDecoration(
                labelText: '10-character building code',
                hintText: 'A2B34CD567')),
        if (error != null) Semantics(liveRegion: true, child: Text(error!)),
        const SizedBox(height: 16),
        OutlinedButton(
            onPressed: () => submit(input.text),
            child: const Text('Find building')),
      ])));
}
