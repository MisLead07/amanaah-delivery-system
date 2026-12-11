import 'package:flutter_bloc/flutter_bloc.dart';

import '../repository/household_repository.dart';
import 'household_state.dart';

class HouseholdCubit extends Cubit<HouseholdState> {
  final HouseholdRepository repository;

  HouseholdCubit(this.repository) : super(const HouseholdState());

  Future<void> loadHouseholds({String? search}) async {
    emit(HouseholdState(status: HouseholdStatus.loading, households: state.households));

    try {
      final households = await repository.getHouseholds(search: search);

      emit(HouseholdState(status: HouseholdStatus.loaded, households: households));
    } catch (e) {
      emit(HouseholdState(status: HouseholdStatus.error, households: state.households, error: e.toString()));
    }
  }

  Future<void> createHousehold(Map<String, dynamic> data) async {
    try {
      await repository.createHousehold(data);
      await loadHouseholds();
    } catch (e) {
      emit(HouseholdState(status: HouseholdStatus.error, households: state.households, error: e.toString()));
      rethrow;
    }
  }

  Future<void> updateHousehold(String id, Map<String, dynamic> data) async {
    try {
      await repository.updateHousehold(id, data);
      await loadHouseholds();
    } catch (e) {
      emit(HouseholdState(status: HouseholdStatus.error, households: state.households, error: e.toString()));
      rethrow;
    }
  }
}
