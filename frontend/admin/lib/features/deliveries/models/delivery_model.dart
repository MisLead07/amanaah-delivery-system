class DeliveryModel {
  final String id;
  final String courierCode;
  final String scheduledDate;
  final String status;
  final String? failureReason;
  final String? completedAt;

  final String householdName;
  final String contactNumber;
  final String address;
  final String? area;
  final String? city;
  final String? postalCode;

  final String assignedTo;
  final String deliveryPartnerName;
  final String deliveryPartnerPhone;

  DeliveryModel({
    required this.id,
    required this.courierCode,
    required this.scheduledDate,
    required this.status,
    this.failureReason,
    this.completedAt,
    required this.householdName,
    required this.contactNumber,
    required this.address,
    this.area,
    this.city,
    this.postalCode,
    required this.assignedTo,
    required this.deliveryPartnerName,
    required this.deliveryPartnerPhone,
  });

  factory DeliveryModel.fromJson(Map<String, dynamic> json) {
    final household = Map<String, dynamic>.from(json['household'] ?? {});
    final partner = Map<String, dynamic>.from(json['deliveryPartner'] ?? {});

    return DeliveryModel(
      id: json['id']?.toString() ?? '',
      courierCode: json['courierCode']?.toString() ?? '',
      scheduledDate: json['scheduledDate']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      failureReason: json['failureReason']?.toString(),
      completedAt: json['completedAt']?.toString(),
      householdName: household['householdName']?.toString() ?? '',
      contactNumber: household['contactNumber']?.toString() ?? '',
      address: household['address']?.toString() ?? '',
      area: household['area']?.toString(),
      city: household['city']?.toString(),
      postalCode: household['postalCode']?.toString(),
      assignedTo: partner['id']?.toString() ?? json['assignedTo']?.toString() ?? '',
      deliveryPartnerName: partner['fullName']?.toString() ?? '',
      deliveryPartnerPhone: partner['phone']?.toString() ?? '',
    );
  }
}
