import '../../../core/network/api_client.dart';

class HouseholdService {
  final ApiClient api;

  HouseholdService(this.api);

  Future<List<dynamic>> getHouseholds({String? search}) async {
    final response = await api.dio.get(
      '/households',
      queryParameters: {if (search != null && search.trim().isNotEmpty) 'search': search.trim()},
    );

    return response.data['data'];
  }

  Future<Map<String, dynamic>> createHousehold(Map<String, dynamic> data) async {
    final response = await api.dio.post('/households', data: data);
    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<Map<String, dynamic>> updateHousehold(String id, Map<String, dynamic> data) async {
    final response = await api.dio.patch('/households/$id', data: data);
    return Map<String, dynamic>.from(response.data['data']);
  }
}
