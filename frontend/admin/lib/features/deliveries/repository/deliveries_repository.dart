import 'dart:typed_data';

import 'package:admin/features/deliveries/models/delivery_proof_model.dart';

import '../models/delivery_model.dart';
import '../services/deliveries_service.dart';

class DeliveriesRepository {
  final DeliveriesService service;

  DeliveriesRepository(this.service);

  Future<List<DeliveryModel>> getDeliveries({String? date}) async {
    final data = await service.getDeliveries(date: date);

    return data.map((item) => DeliveryModel.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  Future<DeliveryModel> getDeliveryById(String id) async {
    final data = await service.getDeliveryById(id);
    return DeliveryModel.fromJson(data);
  }

  Future<DeliveryModel> assignDelivery(String id, {String? assignedTo, String? scheduledDate}) async {
    final data = await service.assignDelivery(id, assignedTo: assignedTo, scheduledDate: scheduledDate);

    return DeliveryModel.fromJson(data);
  }

  Future<DeliveryModel> createDelivery({
    required String courierCode,
    required String householdId,
    required String assignedTo,
    required String scheduledDate,
  }) async {
    final data = await service.createDelivery(
      courierCode: courierCode,
      householdId: householdId,
      assignedTo: assignedTo,
      scheduledDate: scheduledDate,
    );

    return DeliveryModel.fromJson(data);
  }

  Future<DeliveryProofModel> getDeliveryProof(String id) async {
    final data = await service.getDeliveryProof(id);
    return DeliveryProofModel.fromJson(data);
  }

  Future<Uint8List> getDeliverySignature(String id) {
    return service.getDeliverySignature(id);
  }
}
