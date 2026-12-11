class DailySummaryModel {
  final String date;
  final int total;
  final int delivered;
  final int failed;
  final int pending;
  final double completionRate;
  final Map<String, dynamic> failureBreakdown;

  DailySummaryModel({
    required this.date,
    required this.total,
    required this.delivered,
    required this.failed,
    required this.pending,
    required this.completionRate,
    required this.failureBreakdown,
  });

  factory DailySummaryModel.fromJson(Map<String, dynamic> json) {
    return DailySummaryModel(
      date: json['date'] ?? '',
      total: json['total'] ?? 0,
      delivered: json['delivered'] ?? 0,
      failed: json['failed'] ?? 0,
      pending: json['pending'] ?? 0,
      completionRate: (json['completionRate'] as num?)?.toDouble() ?? 0,
      failureBreakdown: Map<String, dynamic>.from(json['failureBreakdown'] ?? {}),
    );
  }
}
