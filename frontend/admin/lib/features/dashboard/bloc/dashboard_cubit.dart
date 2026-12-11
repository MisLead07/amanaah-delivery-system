import 'package:flutter_bloc/flutter_bloc.dart';

import '../repository/dashboard_repository.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final DashboardRepository repository;

  DashboardCubit(this.repository) : super(DashboardState(selectedDate: DateTime.now()));

  String _formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> loadOverview() async {
    emit(state.copyWith(status: DashboardStatus.loading, error: null));

    try {
      final stats = await repository.getOverview();

      emit(state.copyWith(status: DashboardStatus.loaded, stats: stats, error: null));

      await loadDailySummary();
    } catch (e) {
      emit(state.copyWith(status: DashboardStatus.error, error: e.toString()));
    }
  }

  Future<void> loadDailySummary({DateTime? date}) async {
    final selectedDate = date ?? state.selectedDate;

    emit(state.copyWith(selectedDate: selectedDate, dailyLoading: true, dailyError: null));

    try {
      final summary = await repository.getDailySummary(date: _formatDate(selectedDate));

      emit(state.copyWith(dailySummary: summary, dailyLoading: false, dailyError: null));
    } catch (e) {
      emit(state.copyWith(dailyLoading: false, dailyError: e.toString()));
    }
  }

  Future<void> selectDate(DateTime date) async {
    await loadDailySummary(date: date);
  }
}
