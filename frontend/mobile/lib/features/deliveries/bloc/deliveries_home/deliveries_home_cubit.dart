import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../repository/deliveries_repository.dart';
import 'deliveries_home_state.dart';

class DeliveriesHomeCubit extends Cubit<DeliveriesHomeState> {
  final DeliveriesRepository repository;

  late final StreamSubscription<void> _syncSubscription;

  DeliveriesHomeCubit(this.repository) : super(const DeliveriesHomeState()) {
    _syncSubscription = repository.syncChanges.listen((_) {
      loadDeliveries(silent: true);
    });
  }

  Future<void> loadDeliveries({bool silent = false}) async {
    if (!silent) {
      emit(DeliveriesHomeState(status: DeliveryStatus.loading, deliveries: state.deliveries));
    }

    try {
      final deliveries = await repository.getDeliveries();

      emit(DeliveriesHomeState(status: DeliveryStatus.loaded, deliveries: deliveries));
    } catch (e) {
      if (silent) return;

      emit(DeliveriesHomeState(status: DeliveryStatus.error, deliveries: state.deliveries, error: e.toString()));
    }
  }

  @override
  Future<void> close() async {
    await _syncSubscription.cancel();
    return super.close();
  }
}
