import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/features/deliveries/repository/deliveries_repository.dart';

import 'delivery_completion_state.dart';

class DeliveryCompletionCubit extends Cubit<DeliveryCompletionState> {
  final DeliveriesRepository repository;

  DeliveryCompletionCubit(this.repository) : super(const DeliveryCompletionState());

  void setQrToken(String token) {
    final changed = state.qrToken != token;

    emit(
      state.copyWith(
        qrToken: token,
        status: DeliveryCompletionStatus.initial,
        clearItsId: changed,
        clearSignatureBytes: changed,
      ),
    );
  }

  void setItsId(String itsId) {
    emit(state.copyWith(scannedItsId: itsId, status: DeliveryCompletionStatus.initial));
  }

  void setSignatureBytes(List<int> bytes) {
    emit(state.copyWith(signatureBytes: bytes, status: DeliveryCompletionStatus.initial));
  }

  Future<bool> submitDelivered(String deliveryId) async {
    if (state.qrToken == null || state.scannedItsId == null || state.signatureBytes == null) {
      emit(
        state.copyWith(status: DeliveryCompletionStatus.error, error: 'Complete QR, ITS and signature steps first.'),
      );
      return false;
    }

    return _submit(() async {
      final location = await repository.captureLocation();

      return repository.markDelivered(
        deliveryId: deliveryId,
        qrToken: state.qrToken!,
        scannedItsId: state.scannedItsId!,
        signatureBytes: state.signatureBytes!,
        location: location,
      );
    });
  }

  Future<bool> submitFailed({required String deliveryId, required String failureReason}) async {
    return _submit(() async {
      final location = await repository.captureLocation();

      return repository.markFailed(deliveryId: deliveryId, failureReason: failureReason, location: location);
    });
  }

  Future<bool> _submit(Future<Map<String, dynamic>> Function() operation) async {
    emit(state.copyWith(status: DeliveryCompletionStatus.submitting, error: null, queued: false));

    try {
      final result = await operation();

      emit(state.copyWith(status: DeliveryCompletionStatus.success, queued: result['queued'] == true));

      return true;
    } catch (e) {
      emit(state.copyWith(status: DeliveryCompletionStatus.error, error: e.toString()));

      return false;
    }
  }

  Future<bool> verifyQrToken(String deliveryId, String scannedToken) async {
    emit(state.copyWith(status: DeliveryCompletionStatus.initial, error: null));

    try {
      final expectedToken = await repository.getExpectedHouseholdQrToken(deliveryId);

      if (scannedToken.trim() != expectedToken.trim()) {
        emit(
          state.copyWith(
            status: DeliveryCompletionStatus.error,
            error: 'Incorrect household QR code. Please scan the QR for this delivery.',
            clearQrToken: true,
            clearItsId: true,
            clearSignatureBytes: true,
          ),
        );

        return false;
      }

      setQrToken(scannedToken.trim());
      return true;
    } catch (e) {
      emit(
        state.copyWith(
          status: DeliveryCompletionStatus.error,
          error: e.toString().replaceFirst('Exception: ', ''),
          clearQrToken: true,
          clearItsId: true,
          clearSignatureBytes: true,
        ),
      );

      return false;
    }
  }
}
