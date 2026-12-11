import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile/features/deliveries/models/delivery_location_model.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';

class DeliveriesService {
  final ApiClient api;
  final Uuid _uuid = const Uuid();

  DeliveriesService(this.api);

  Future<dynamic> getDeliveries() async {
    final response = await api.dio.get('/deliveries');
    return response.data['data'];
  }

  Future<dynamic> getDeliveryById(String id) async {
    final response = await api.dio.get('/deliveries/$id');
    return response.data['data'];
  }

  Future<String> uploadSignature(List<int> bytes) async {
    final formData = FormData.fromMap({'signature': MultipartFile.fromBytes(bytes, filename: 'signature.png')});

    final response = await api.dio.post('/sync/signatures', data: formData);

    return response.data['data']['signaturePath'] as String;
  }

  Future<DeliveryLocationModel> captureLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception('Please enable device location services.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception('Location permission was denied.');
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is permanently denied. Enable it in settings.');
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
    );

    return DeliveryLocationModel(
      latitude: position.latitude,
      longitude: position.longitude,
      recordedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  Future<Map<String, dynamic>> markDelivered({
    required String deliveryId,
    required String qrToken,
    required String scannedItsId,
    required String signaturePath,
    required DeliveryLocationModel location,
    String? operationId,
  }) {
    return _postOperation({
      'deliveryId': deliveryId,
      'qrToken': qrToken,
      'operationType': 'MARK_DELIVERED',
      'scannedItsId': scannedItsId,
      'signaturePath': signaturePath,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'recordedAt': location.recordedAt,
    }, operationId: operationId);
  }

  Future<Map<String, dynamic>> markFailed({
    required String deliveryId,
    required String qrToken,
    required String failureReason,
    required DeliveryLocationModel location,
    String? operationId,
  }) {
    return _postOperation({
      'deliveryId': deliveryId,
      'qrToken': qrToken,
      'operationType': 'MARK_FAILED',
      'failureReason': failureReason,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'recordedAt': location.recordedAt,
    }, operationId: operationId);
  }

  Future<Map<String, dynamic>> _postOperation(Map<String, dynamic> payload, {String? operationId}) async {
    final response = await api.dio.post(
      '/sync/operations',
      data: {'operationId': operationId ?? _uuid.v4(), ...payload},
    );

    return Map<String, dynamic>.from(response.data);
  }

  Future<Map<String, dynamic>> syncQueuedOperation(Map<String, dynamic> payload) async {
    final response = await api.dio.post('/sync/operations', data: payload);

    return Map<String, dynamic>.from(response.data);
  }
}
