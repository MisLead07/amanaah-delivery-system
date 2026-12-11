import 'package:flutter_bloc/flutter_bloc.dart';

import '../repository/deliveries_repository.dart';
import 'deliveries_state.dart';

class DeliveriesCubit extends Cubit<DeliveriesState> {
  final DeliveriesRepository repository;

  DeliveriesCubit(this.repository) : super(const DeliveriesState());

  Future<void> loadDeliveries({String? date}) async {
    emit(DeliveriesState(status: DeliveriesStatus.loading, deliveries: state.deliveries));

    try {
      final deliveries = await repository.getDeliveries(date: date);

      emit(DeliveriesState(status: DeliveriesStatus.loaded, deliveries: deliveries));
    } catch (e) {
      emit(DeliveriesState(status: DeliveriesStatus.error, deliveries: state.deliveries, error: e.toString()));
    }
  }

  Future<void> loadDeliveryProof(String id) async {
    emit(DeliveriesState(status: state.status, deliveries: state.deliveries, proofStatus: ProofStatus.loading));

    try {
      final proof = await repository.getDeliveryProof(id);
      final signature = await repository.getDeliverySignature(id);

      emit(
        DeliveriesState(
          status: state.status,
          deliveries: state.deliveries,
          proofStatus: ProofStatus.loaded,
          proof: proof,
          signature: signature,
        ),
      );
    } catch (e) {
      emit(
        DeliveriesState(
          status: state.status,
          deliveries: state.deliveries,
          proofStatus: ProofStatus.error,
          proofError: e.toString(),
        ),
      );
    }
  }

  Future<void> assignDelivery(String id, {String? assignedTo, String? scheduledDate}) async {
    try {
      await repository.assignDelivery(id, assignedTo: assignedTo, scheduledDate: scheduledDate);

      await loadDeliveries();
    } catch (e) {
      emit(DeliveriesState(status: DeliveriesStatus.error, deliveries: state.deliveries, error: e.toString()));

      rethrow;
    }
  }

  Future<void> createDelivery({
    required String courierCode,
    required String householdId,
    required String assignedTo,
    required String scheduledDate,
  }) async {
    await repository.createDelivery(
      courierCode: courierCode,
      householdId: householdId,
      assignedTo: assignedTo,
      scheduledDate: scheduledDate,
    );

    await loadDeliveries();
  }
}
