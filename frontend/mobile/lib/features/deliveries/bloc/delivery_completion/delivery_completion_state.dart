enum DeliveryCompletionStatus { initial, submitting, success, error }

class DeliveryCompletionState {
  final DeliveryCompletionStatus status;
  final String? qrToken;
  final String? scannedItsId;
  final List<int>? signatureBytes;
  final String? error;
  final bool queued;

  const DeliveryCompletionState({
    this.status = DeliveryCompletionStatus.initial,
    this.qrToken,
    this.scannedItsId,
    this.signatureBytes,
    this.error,
    this.queued = false,
  });

  DeliveryCompletionState copyWith({
    DeliveryCompletionStatus? status,
    String? qrToken,
    String? scannedItsId,
    List<int>? signatureBytes,
    String? error,
    bool? queued,
    bool clearQrToken = false,
    bool clearItsId = false,
    bool clearSignatureBytes = false,
  }) {
    return DeliveryCompletionState(
      status: status ?? this.status,
      qrToken: clearQrToken ? null : qrToken ?? this.qrToken,
      scannedItsId: clearItsId ? null : scannedItsId ?? this.scannedItsId,
      signatureBytes: clearSignatureBytes ? null : signatureBytes ?? this.signatureBytes,
      error: error,
      queued: queued ?? this.queued,
    );
  }
}
