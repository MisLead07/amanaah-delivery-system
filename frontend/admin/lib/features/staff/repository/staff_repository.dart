import '../models/delivery_partner_model.dart';
import '../services/staff_service.dart';

class StaffRepository {
  final StaffService service;

  StaffRepository(this.service);

  Future<List<DeliveryPartnerModel>> getDeliveryPartners() async {
    final data = await service.getDeliveryPartners();

    return data.map((item) => DeliveryPartnerModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  Future<void> createDeliveryPartner({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    await service.createDeliveryPartner(fullName: fullName, email: email, phone: phone, password: password);
  }

  Future<void> updateStatus(String id, bool isActive) {
    return service.updateStatus(id, isActive);
  }
}
