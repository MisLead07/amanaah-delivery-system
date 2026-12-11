class HouseholdModel {
  final String id;
  final String householdName;
  final String contactNumber;
  final String address;
  final String? area;
  final String? city;
  final String? postalCode;
  final String qrToken;
  final double? latitude;
  final double? longitude;

  const HouseholdModel({
    required this.id,
    required this.householdName,
    required this.contactNumber,
    required this.address,
    this.area,
    this.city,
    this.postalCode,
    required this.qrToken,
    this.latitude,
    this.longitude,
  });

  factory HouseholdModel.fromJson(Map<String, dynamic> json) {
    final lat = json['lat'] ?? json['latitude'];
    final lon = json['lon'] ?? json['longitude'];

    return HouseholdModel(
      id: json['id']?.toString() ?? '',
      householdName: json['householdName']?.toString() ?? '',
      contactNumber: json['contactNumber']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      area: json['area']?.toString(),
      city: json['city']?.toString(),
      postalCode: json['postalCode']?.toString(),
      qrToken: json['qrToken']?.toString() ?? '',
      latitude: lat == null ? null : double.tryParse(lat.toString()),
      longitude: lon == null ? null : double.tryParse(lon.toString()),
    );
  }
}
