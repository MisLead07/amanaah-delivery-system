import '../models/delivery_model.dart';
import '../models/delivery_proof_model.dart';
import 'dart:typed_data';

enum DeliveriesStatus { initial, loading, loaded, error }

enum ProofStatus { initial, loading, loaded, error }

class DeliveriesState {
  final DeliveriesStatus status;
  final List<DeliveryModel> deliveries;
  final String? error;

  final ProofStatus proofStatus;
  final DeliveryProofModel? proof;
  final Uint8List? signature;
  final String? proofError;

  const DeliveriesState({
    this.status = DeliveriesStatus.initial,
    this.deliveries = const [],
    this.error,
    this.proofStatus = ProofStatus.initial,
    this.proof,
    this.signature,
    this.proofError,
  });
}
