import '../../models/delivery_model.dart';

enum DeliveryStatus { initial, loading, loaded, error }

class DeliveriesHomeState {
  final DeliveryStatus status;
  final List<DeliveryModel> deliveries;
  final String? error;

  const DeliveriesHomeState({this.status = DeliveryStatus.initial, this.deliveries = const [], this.error});
}
