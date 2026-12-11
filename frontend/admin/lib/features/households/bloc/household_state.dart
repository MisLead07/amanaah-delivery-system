import '../models/household_model.dart';

enum HouseholdStatus { initial, loading, loaded, error }

class HouseholdState {
  final HouseholdStatus status;
  final List<HouseholdModel> households;
  final String? error;

  const HouseholdState({this.status = HouseholdStatus.initial, this.households = const [], this.error});
}
