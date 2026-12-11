import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'dart:typed_data';

class DeliveriesService {
  final ApiClient api;

  DeliveriesService(this.api);

  Future<List<dynamic>> getDeliveries({String? date}) async {
    final response = await api.dio.get('/deliveries', queryParameters: {if (date != null) 'date': date});

    return List<dynamic>.from(response.data['data'] ?? []);
  }

  Future<Map<String, dynamic>> getDeliveryById(String id) async {
    final response = await api.dio.get('/deliveries/$id');
    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<Map<String, dynamic>> assignDelivery(String id, {String? assignedTo, String? scheduledDate}) async {
    final response = await api.dio.patch(
      '/deliveries/$id/assign',
      data: {
        if (assignedTo != null) 'assignedTo': assignedTo,
        if (scheduledDate != null) 'scheduledDate': scheduledDate,
      },
    );

    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<Map<String, dynamic>> createDelivery({
    required String courierCode,
    required String householdId,
    required String assignedTo,
    required String scheduledDate,
  }) async {
    final response = await api.dio.post(
      '/deliveries',
      data: {
        'courierCode': courierCode,
        'householdId': householdId,
        'assignedTo': assignedTo,
        'scheduledDate': scheduledDate,
      },
    );

    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<Map<String, dynamic>> getDeliveryProof(String id) async {
    final response = await api.dio.get('/deliveries/$id/proof');

    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<Uint8List> getDeliverySignature(String id) async {
    final response = await api.dio.get<List<int>>(
      '/deliveries/$id/proof/signature',
      options: Options(responseType: ResponseType.bytes),
    );

    return Uint8List.fromList(response.data!);
  }
}
