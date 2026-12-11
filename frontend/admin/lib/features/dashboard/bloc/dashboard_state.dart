import '../models/dashboard_stats_model.dart';
import '../models/daily_summary_model.dart';

enum DashboardStatus { initial, loading, loaded, error }

class DashboardState {
  final DashboardStatus status;
  final DashboardStatsModel? stats;
  final DailySummaryModel? dailySummary;
  final bool dailyLoading;
  final String? error;
  final String? dailyError;
  final DateTime selectedDate;

  const DashboardState({
    this.status = DashboardStatus.initial,
    this.stats,
    this.dailySummary,
    this.dailyLoading = false,
    this.error,
    this.dailyError,
    required this.selectedDate,
  });

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardStatsModel? stats,
    DailySummaryModel? dailySummary,
    bool? dailyLoading,
    String? error,
    String? dailyError,
    DateTime? selectedDate,
  }) {
    return DashboardState(
      status: status ?? this.status,
      stats: stats ?? this.stats,
      dailySummary: dailySummary ?? this.dailySummary,
      dailyLoading: dailyLoading ?? this.dailyLoading,
      error: error,
      dailyError: dailyError,
      selectedDate: selectedDate ?? this.selectedDate,
    );
  }
}
