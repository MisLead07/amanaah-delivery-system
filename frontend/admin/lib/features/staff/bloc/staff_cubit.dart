import 'package:flutter_bloc/flutter_bloc.dart';

import '../repository/staff_repository.dart';
import 'staff_state.dart';

class StaffCubit extends Cubit<StaffState> {
  final StaffRepository repository;

  StaffCubit(this.repository) : super(const StaffState());

  Future<void> loadPartners() async {
    emit(StaffState(status: StaffStatus.loading, partners: state.partners));

    try {
      final partners = await repository.getDeliveryPartners();

      emit(StaffState(status: StaffStatus.loaded, partners: partners));
    } catch (e) {
      emit(StaffState(status: StaffStatus.error, partners: state.partners, error: e.toString()));
    }
  }

  Future<void> createPartner({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    await repository.createDeliveryPartner(fullName: fullName, email: email, phone: phone, password: password);

    await loadPartners();
  }

  Future<void> updatePartnerStatus(String id, bool isActive) async {
    await repository.updateStatus(id, isActive);
    await loadPartners();
  }
}
