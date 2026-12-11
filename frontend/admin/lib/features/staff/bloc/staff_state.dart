import '../models/delivery_partner_model.dart';

enum StaffStatus { initial, loading, loaded, error }

class StaffState {
  final StaffStatus status;
  final List<DeliveryPartnerModel> partners;
  final String? error;

  const StaffState({this.status = StaffStatus.initial, this.partners = const [], this.error});
}
