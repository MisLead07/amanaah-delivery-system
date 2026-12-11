import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/features/deliveries/repository/deliveries_repository.dart';

import 'delivery_details_state.dart';

class DeliveryDetailsCubit extends Cubit<DeliveryDetailsState> {
  final DeliveriesRepository repository;

  DeliveryDetailsCubit(this.repository) : super(const DeliveryDetailsState());

  Future<void> loadDelivery(String id) async {
    emit(DeliveryDetailsState(status: DeliveryDetailsStatus.loading, delivery: state.delivery));

    try {
      final delivery = await repository.getDeliveryById(id);

      emit(DeliveryDetailsState(status: DeliveryDetailsStatus.loaded, delivery: delivery));
    } catch (e) {
      emit(DeliveryDetailsState(status: DeliveryDetailsStatus.error, delivery: state.delivery, error: e.toString()));
    }
  }
}
