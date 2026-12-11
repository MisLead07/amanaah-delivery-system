class DeliveryModel {
  final String id;
  final String courierCode;
  final String householdName;
  final String contactNumber;
  final String address;
  final String status;
  final String scheduledDate;
  final double? latitude;
  final double? longitude;
  final String? syncStatus;

  DeliveryModel({
    required this.id,
    required this.courierCode,
    required this.householdName,
    required this.contactNumber,
    required this.address,
    required this.status,
    required this.scheduledDate,
    this.latitude,
    this.longitude,
    this.syncStatus,
  });

  factory DeliveryModel.fromJson(Map<String, dynamic> json) {
    final household = json['household'] ?? {};
    final deliveryStatus = json['status'] ?? 'PENDING';

    return DeliveryModel(
      id: json['id'].toString(),
      courierCode: json['courierCode'] ?? '',
      householdName: household['householdName'] ?? household['name'] ?? '',
      contactNumber: household['contactNumber'] ?? household['contact'] ?? '',
      address: household['address'] ?? '',
      status: deliveryStatus,
      scheduledDate: json['scheduledDate']?.toString() ?? '',
      latitude: household['latitude'] == null ? null : double.tryParse(household['latitude'].toString()),
      longitude: household['longitude'] == null ? null : double.tryParse(household['longitude'].toString()),
      syncStatus: json['_syncStatus'] ?? (['DELIVERED', 'FAILED'].contains(deliveryStatus) ? 'SYNCED' : null),
    );
  }
}
