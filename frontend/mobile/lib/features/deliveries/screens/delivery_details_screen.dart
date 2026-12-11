import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/features/deliveries/bloc/delivery_details/delivery_details_cubit.dart';
import 'package:mobile/features/deliveries/bloc/delivery_details/delivery_details_state.dart';
import 'package:mobile/features/deliveries/screens/delivery_completion_screen.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../injection_container.dart';
import '../models/delivery_model.dart';

class DeliveryDetailsScreen extends StatefulWidget {
  final String deliveryId;

  const DeliveryDetailsScreen({super.key, required this.deliveryId});

  @override
  State<DeliveryDetailsScreen> createState() => _DeliveryDetailsScreenState();
}

class _DeliveryDetailsScreenState extends State<DeliveryDetailsScreen> {
  Future<void> callHousehold(String number) async {
    final uri = Uri(scheme: 'tel', path: number);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> openMaps(DeliveryModel delivery) async {
    final latitude = delivery.latitude;
    final longitude = delivery.longitude;

    final destination = latitude != null && longitude != null ? '$latitude,$longitude' : delivery.address;

    final uri = Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': destination});

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Color statusColor(String status) {
    switch (status) {
      case 'DELIVERED':
        return Colors.green;
      case 'FAILED':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Widget detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 4),
          Text(value.isEmpty ? 'Not available' : value, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }

  Future<void> openCompletionScreen() async {
    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DeliveryCompletionScreen(deliveryId: widget.deliveryId)),
    );

    if (completed == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DeliveryDetailsCubit>()..loadDelivery(widget.deliveryId),
      child: Scaffold(
        appBar: AppBar(title: const Text('Delivery Details')),
        body: BlocBuilder<DeliveryDetailsCubit, DeliveryDetailsState>(
          builder: (context, state) {
            final delivery = state.delivery;

            if (state.status == DeliveryDetailsStatus.loading && delivery == null) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.status == DeliveryDetailsStatus.error && delivery == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Unable to load delivery details.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        context.read<DeliveryDetailsCubit>().loadDelivery(widget.deliveryId);
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            if (delivery == null) {
              return const Center(child: Text('No Delivery Found'));
            }

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (state.status == DeliveryDetailsStatus.loading)
                  const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator()),

                if (state.status == DeliveryDetailsStatus.error && state.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      state.error!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),

                Text(delivery.householdName, style: Theme.of(context).textTheme.headlineSmall),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    label: Text(delivery.status),
                    labelStyle: TextStyle(color: statusColor(delivery.status), fontWeight: FontWeight.bold),
                    backgroundColor: statusColor(delivery.status).withValues(alpha: 0.10),
                  ),
                ),

                const Divider(height: 28),

                detailRow('Courier Code', delivery.courierCode),
                detailRow('Contact Number', delivery.contactNumber),
                detailRow('Address', delivery.address),
                detailRow(
                  'Coordinates',
                  delivery.latitude != null && delivery.longitude != null
                      ? '${delivery.latitude}, ${delivery.longitude}'
                      : 'Not available',
                ),

                if (delivery.status == 'PENDING') ...[
                  const SizedBox(height: 24),

                  OutlinedButton.icon(
                    onPressed: delivery.contactNumber.isEmpty ? null : () => callHousehold(delivery.contactNumber),
                    icon: const Icon(Icons.call),
                    label: const Text('Call Household'),
                  ),

                  const SizedBox(height: 12),

                  ElevatedButton.icon(
                    onPressed: delivery.address.isEmpty && (delivery.latitude == null || delivery.longitude == null)
                        ? null
                        : () => openMaps(delivery),
                    icon: const Icon(Icons.directions),
                    label: const Text('Navigate to Household'),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: openCompletionScreen,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Complete Delivery'),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
