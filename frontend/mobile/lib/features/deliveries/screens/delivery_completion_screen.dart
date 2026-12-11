import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mobile/features/deliveries/bloc/delivery_completion/delivery_completion_cubit.dart';
import 'package:mobile/features/deliveries/bloc/delivery_completion/delivery_completion_state.dart';

import '../../../injection_container.dart';
import 'qr_scanner_screen.dart';
import 'its_scanner_screen.dart';
import 'signature_screen.dart';

class DeliveryCompletionScreen extends StatelessWidget {
  final String deliveryId;

  const DeliveryCompletionScreen({super.key, required this.deliveryId});

  Future<bool> _scanQr(BuildContext context) async {
    final token = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const QrScannerScreen()));

    if (token == null || !context.mounted) return false;

    final verified = await context.read<DeliveryCompletionCubit>().verifyQrToken(deliveryId, token);

    if (!context.mounted) return false;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          verified
              ? 'Household QR verified successfully.'
              : context.read<DeliveryCompletionCubit>().state.error ?? 'QR verification failed.',
        ),
      ),
    );

    return verified;
  }

  Future<void> _scanIts(BuildContext context) async {
    final itsId = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ItsScannerScreen()));

    if (itsId != null && context.mounted) {
      context.read<DeliveryCompletionCubit>().setItsId(itsId);
    }
  }

  Future<void> _captureSignature(BuildContext context) async {
    final bytes = await Navigator.push<List<int>>(context, MaterialPageRoute(builder: (_) => const SignatureScreen()));

    if (bytes != null && context.mounted) {
      context.read<DeliveryCompletionCubit>().setSignatureBytes(bytes);
    }
  }

  Future<void> _markFailed(BuildContext context) async {
    final cubit = context.read<DeliveryCompletionCubit>();

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Select failure reason'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 'NOT_AT_HOME'),
            child: const Text('Not at home'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 'WRONG_ADDRESS'),
            child: const Text('Wrong address'),
          ),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'REFUSED'), child: const Text('Refused')),
        ],
      ),
    );

    if (reason == null || !context.mounted) return;

    await cubit.submitFailed(deliveryId: deliveryId, failureReason: reason);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DeliveryCompletionCubit>(),
      child: BlocListener<DeliveryCompletionCubit, DeliveryCompletionState>(
        listener: (context, state) {
          if (state.status == DeliveryCompletionStatus.success) {
            final message = state.queued
                ? 'Saved offline. This delivery will sync when internet returns.'
                : 'Delivery submitted successfully.';

            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

            Navigator.pop(context, true);
          }
        },
        child: Builder(
          builder: (context) {
            return Scaffold(
              appBar: AppBar(title: const Text('Complete Delivery')),
              body: BlocBuilder<DeliveryCompletionCubit, DeliveryCompletionState>(
                builder: (context, state) {
                  final cubit = context.read<DeliveryCompletionCubit>();

                  final submitting = state.status == DeliveryCompletionStatus.submitting;

                  final qrVerified = state.qrToken != null;

                  final itsScanned = state.scannedItsId != null;

                  final signatureCaptured = state.signatureBytes != null;

                  final allStepsCompleted = qrVerified && itsScanned && signatureCaptured;

                  return AbsorbPointer(
                    absorbing: submitting,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        _step(title: 'Household QR Code', completed: qrVerified, onPressed: () => _scanQr(context)),
                        const SizedBox(height: 16),

                        _step(
                          title: 'Recipient ITS Card',
                          completed: itsScanned,
                          onPressed: qrVerified ? () => _scanIts(context) : null,
                        ),
                        const SizedBox(height: 16),

                        _step(
                          title: 'Recipient Signature',
                          completed: signatureCaptured,
                          onPressed: qrVerified ? () => _captureSignature(context) : null,
                        ),
                        const SizedBox(height: 24),

                        if (state.error != null) ...[
                          Text(state.error!, style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 12),
                        ],

                        ElevatedButton(
                          onPressed: allStepsCompleted ? () => cubit.submitDelivered(deliveryId) : null,
                          child: submitting ? const CircularProgressIndicator() : const Text('Mark as Delivered'),
                        ),
                        const SizedBox(height: 12),

                        OutlinedButton(
                          onPressed: allStepsCompleted ? null : () => _markFailed(context),
                          child: const Text('Mark as Failed'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _step({required String title, required bool completed, required VoidCallback? onPressed}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      leading: Icon(
        completed ? Icons.check_circle : Icons.radio_button_unchecked,
        color: completed ? Colors.green : Colors.grey,
      ),
      title: Text(title),
      trailing: TextButton(onPressed: onPressed, child: Text(completed ? 'Rescan' : 'Scan')),
    );
  }
}
