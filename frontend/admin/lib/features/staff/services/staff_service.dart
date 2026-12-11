import '../../../core/network/api_client.dart';

class StaffService {
  final ApiClient api;

  StaffService(this.api);

  Future<List<dynamic>> getDeliveryPartners() async {
    final response = await api.dio.get('/users');
    return List<dynamic>.from(response.data['data'] ?? []);
  }

  Future<dynamic> createDeliveryPartner({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await api.dio.post(
      '/users',
      data: {'fullName': fullName, 'email': email, 'phone': phone, 'password': password},
    );

    return response.data['data'];
  }

  Future<void> updateStatus(String id, bool isActive) async {
    await api.dio.patch('/users/$id/status', data: {'isActive': isActive});
  }
}
