import '../models/household_model.dart';
import '../services/household_service.dart';

class HouseholdRepository {
  final HouseholdService service;

  HouseholdRepository(this.service);

  Future<List<HouseholdModel>> getHouseholds({String? search}) async {
    final data = await service.getHouseholds(search: search);

    return data.map<HouseholdModel>((item) => HouseholdModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  Future<HouseholdModel> createHousehold(Map<String, dynamic> data) async {
    final result = await service.createHousehold(data);
    return HouseholdModel.fromJson(result);
  }

  Future<HouseholdModel> updateHousehold(String id, Map<String, dynamic> data) async {
    final result = await service.updateHousehold(id, data);
    return HouseholdModel.fromJson(result);
  }
}
