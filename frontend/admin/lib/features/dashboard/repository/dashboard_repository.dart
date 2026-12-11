import '../models/dashboard_stats_model.dart';
import '../models/daily_summary_model.dart';
import '../services/dashboard_service.dart';

class DashboardRepository {
  final DashboardService service;

  DashboardRepository(this.service);

  Future<DashboardStatsModel> getOverview() async {
    final data = await service.getOverview();
    return DashboardStatsModel.fromJson(Map<String, dynamic>.from(data));
  }

  Future<DailySummaryModel> getDailySummary({String? date, String? userId}) async {
    final data = await service.getDailySummary(date: date, userId: userId);
    return DailySummaryModel.fromJson(Map<String, dynamic>.from(data));
  }
}
