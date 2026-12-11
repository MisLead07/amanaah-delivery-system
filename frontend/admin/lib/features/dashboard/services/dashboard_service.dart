import '../../../core/network/api_client.dart';

class DashboardService {
  final ApiClient api;

  DashboardService(this.api);

  Future<dynamic> getOverview() async {
    final response = await api.dio.get('/summary/overview');
    return response.data['data'];
  }

  Future<dynamic> getDailySummary({String? date, String? userId}) async {
    final response = await api.dio.get(
      '/summary/daily',
      queryParameters: {if (date != null) 'date': date, if (userId != null) 'userId': userId},
    );
    return response.data['data'];
  }
}
