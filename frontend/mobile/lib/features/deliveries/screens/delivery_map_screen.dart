import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/delivery_model.dart';
import 'delivery_details_screen.dart';

class DeliveryMapScreen extends StatelessWidget {
  final List<DeliveryModel> deliveries;
  final VoidCallback onDeliveryCompleted;

  const DeliveryMapScreen({super.key, required this.deliveries, required this.onDeliveryCompleted});

  Color _statusColor(String status) {
    switch (status) {
      case 'DELIVERED':
        return Colors.green;
      case 'FAILED':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mappedDeliveries = deliveries.where((delivery) {
      return delivery.latitude != null &&
          delivery.longitude != null &&
          delivery.latitude! >= -90 &&
          delivery.latitude! <= 90 &&
          delivery.longitude! >= -180 &&
          delivery.longitude! <= 180;
    }).toList();

    final initialCenter = mappedDeliveries.isNotEmpty
        ? LatLng(mappedDeliveries.first.latitude!, mappedDeliveries.first.longitude!)
        : const LatLng(19.0760, 72.8777);

    return Scaffold(
      appBar: AppBar(title: const Text('Delivery Map')),
      body: mappedDeliveries.isEmpty
          ? const Center(child: Text('No delivery locations available.', textAlign: TextAlign.center))
          : FlutterMap(
              options: MapOptions(initialCenter: initialCenter, initialZoom: 12),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.amaanah.mobile',
                ),
                MarkerLayer(
                  markers: mappedDeliveries.map((delivery) {
                    return Marker(
                      point: LatLng(delivery.latitude!, delivery.longitude!),
                      width: 45,
                      height: 55,
                      child: GestureDetector(
                        onTap: () async {
                          final completed = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(builder: (_) => DeliveryDetailsScreen(deliveryId: delivery.id)),
                          );

                          if (completed == true) {
                            onDeliveryCompleted();
                          }
                        },
                        child: Icon(Icons.location_on, size: 42, color: _statusColor(delivery.status)),
                      ),
                    );
                  }).toList(),
                ),
                RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
              ],
            ),
    );
  }
}
