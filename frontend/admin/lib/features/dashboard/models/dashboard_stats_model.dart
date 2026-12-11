class DashboardStatsModel {
  final int totalDeliveries;
  final int delivered;
  final int failed;
  final int pending;
  final double completionRate;
  final Map<String, dynamic> failureBreakdown;

  DashboardStatsModel({
    required this.totalDeliveries,
    required this.delivered,
    required this.failed,
    required this.pending,
    required this.completionRate,
    required this.failureBreakdown,
  });

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      totalDeliveries: json['totalDeliveries'] ?? 0,
      delivered: json['delivered'] ?? 0,
      failed: json['failed'] ?? 0,
      pending: json['pending'] ?? 0,
      completionRate: (json['completionRate'] as num?)?.toDouble() ?? 0,
      failureBreakdown: Map<String, dynamic>.from(json['failureBreakdown'] ?? {}),
    );
  }
}
