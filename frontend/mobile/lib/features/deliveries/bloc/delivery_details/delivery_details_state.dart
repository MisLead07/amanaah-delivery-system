import 'package:mobile/features/deliveries/models/delivery_model.dart';

enum DeliveryDetailsStatus { initial, loading, loaded, error }

class DeliveryDetailsState {
  final DeliveryDetailsStatus status;
  final DeliveryModel? delivery;
  final String? error;

  const DeliveryDetailsState({this.status = DeliveryDetailsStatus.initial, this.delivery, this.error});
}
