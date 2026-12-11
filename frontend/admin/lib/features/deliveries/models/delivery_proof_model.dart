class DeliveryProofModel {
  final String scannedItsId;
  final String latitude;
  final String longitude;
  final String recordedAt;
  final String signaturePath;

  DeliveryProofModel({
    required this.scannedItsId,
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    required this.signaturePath,
  });

  factory DeliveryProofModel.fromJson(Map<String, dynamic> json) {
    return DeliveryProofModel(
      scannedItsId: json['scannedItsId']?.toString() ?? '',
      latitude: json['latitude']?.toString() ?? '',
      longitude: json['longitude']?.toString() ?? '',
      recordedAt: json['recordedAt']?.toString() ?? '',
      signaturePath: json['signaturePath']?.toString() ?? '',
    );
  }
}
