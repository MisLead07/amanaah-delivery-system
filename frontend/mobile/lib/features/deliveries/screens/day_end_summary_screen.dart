import 'package:flutter/material.dart';

import '../models/delivery_model.dart';

class DayEndSummaryScreen extends StatelessWidget {
  final List<DeliveryModel> deliveries;

  const DayEndSummaryScreen({super.key, required this.deliveries});

  @override
  Widget build(BuildContext context) {
    final total = deliveries.length;
    final delivered = deliveries.where((d) => d.status == 'DELIVERED').length;
    final failed = deliveries.where((d) => d.status == 'FAILED').length;
    final pending = deliveries.where((d) => d.status == 'PENDING').length;

    final completed = delivered + failed;
    final percentage = total == 0 ? 0.0 : completed / total;

    return Scaffold(
      appBar: AppBar(title: const Text('Day-end Summary')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text("Today's Delivery Performance", style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('$completed of $total deliveries completed', style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 20),
          LinearProgressIndicator(value: percentage, minHeight: 12, borderRadius: BorderRadius.circular(8)),
          const SizedBox(height: 10),
          Text(
            '${(percentage * 100).toStringAsFixed(1)}% completion',
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          _summaryCard('Total Assigned', total, Colors.blue),
          _summaryCard('Delivered', delivered, Colors.green),
          _summaryCard('Failed', failed, Colors.red),
          _summaryCard('Pending', pending, Colors.orange),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                pending == 0
                    ? 'All assigned deliveries have been attempted.'
                    : '$pending deliveries are still pending.',
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String label, int count, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.circle, color: color, size: 14),
        ),
        title: Text(label),
        trailing: Text(
          '$count',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
        ),
      ),
    );
  }
}
