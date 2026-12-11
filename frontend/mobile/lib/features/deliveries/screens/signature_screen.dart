import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

class SignatureScreen extends StatefulWidget {
  const SignatureScreen({super.key});

  @override
  State<SignatureScreen> createState() => _SignatureScreenState();
}

class _SignatureScreenState extends State<SignatureScreen> {
  late final SignatureController controller;
  String? validationError;
  bool saving = false;

  @override
  void initState() {
    super.initState();

    controller = SignatureController(penStrokeWidth: 3, penColor: Colors.black, exportBackgroundColor: Colors.white);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> saveSignature() async {
    if (controller.isEmpty) {
      setState(() => validationError = 'Please provide a signature.');
      return;
    }

    setState(() {
      validationError = null;
      saving = true;
    });

    try {
      final bytes = await controller.toPngBytes();

      if (!mounted) return;

      if (bytes == null) {
        setState(() {
          saving = false;
          validationError = 'Could not save the signature. Please try again.';
        });
        return;
      }

      Navigator.pop(context, bytes);
    } catch (_) {
      if (!mounted) return;

      setState(() {
        saving = false;
        validationError = 'Could not save the signature. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recipient Signature')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Please ask the recipient to sign below.', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Signature(controller: controller, backgroundColor: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: saving
                  ? null
                  : () {
                      controller.clear();
                      setState(() => validationError = null);
                    },
              icon: const Icon(Icons.clear),
              label: const Text('Clear Signature'),
            ),
            if (validationError != null)
              Text(
                validationError!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: saving ? null : saveSignature,
              child: saving ? const CircularProgressIndicator() : const Text('Save Signature'),
            ),
          ],
        ),
      ),
    );
  }
}
