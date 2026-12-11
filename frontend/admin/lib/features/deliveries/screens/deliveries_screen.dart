import 'package:admin/features/deliveries/screens/create_delivery_dialog.dart';
import 'package:intl/intl.dart';
import 'package:admin/features/staff/bloc/staff_cubit.dart';
import 'package:admin/features/staff/bloc/staff_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../injection_container.dart';
import '../bloc/deliveries_cubit.dart';
import '../bloc/deliveries_state.dart';
import '../models/delivery_model.dart';

class DeliveriesScreen extends StatelessWidget {
  const DeliveriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<DeliveriesCubit>()..loadDeliveries(), child: const _DeliveriesView());
  }
}

class _DeliveriesView extends StatefulWidget {
  const _DeliveriesView();

  @override
  State<_DeliveriesView> createState() => _DeliveriesViewState();
}

class _DeliveriesViewState extends State<_DeliveriesView> {
  final searchController = TextEditingController();

  String searchQuery = '';
  String selectedStatus = 'ALL';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<DeliveryModel> filterDeliveries(List<DeliveryModel> deliveries) {
    return deliveries.where((delivery) {
      final query = searchQuery.toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          delivery.courierCode.toLowerCase().contains(query) ||
          delivery.householdName.toLowerCase().contains(query) ||
          delivery.address.toLowerCase().contains(query) ||
          delivery.deliveryPartnerName.toLowerCase().contains(query) ||
          delivery.deliveryPartnerPhone.contains(query);

      final matchesStatus = selectedStatus == 'ALL' || delivery.status == selectedStatus;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _showAssignmentDialog(BuildContext context, DeliveryModel delivery) async {
    final staffCubit = sl<StaffCubit>();

    String? selectedPartnerId = delivery.assignedTo.isEmpty ? null : delivery.assignedTo;

    DateTime selectedDate = DateTime.tryParse(delivery.scheduledDate) ?? DateTime.now();

    bool saving = false;

    await staffCubit.loadPartners();

    if (!context.mounted) {
      await staffCubit.close();
      return;
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return BlocProvider.value(
          value: staffCubit,
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: const Text('Reassign delivery'),
                content: SizedBox(
                  width: 400,
                  child: BlocBuilder<StaffCubit, StaffState>(
                    builder: (context, state) {
                      if (state.status == StaffStatus.loading) {
                        return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
                      }

                      if (state.status == StaffStatus.error) {
                        return Text(state.error ?? 'Unable to load staff');
                      }

                      final activePartners = state.partners.where((partner) => partner.isActive).toList();

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: activePartners.any((partner) => partner.id == selectedPartnerId)
                                ? selectedPartnerId
                                : null,
                            decoration: const InputDecoration(labelText: 'Delivery partner'),
                            items: activePartners.map((partner) {
                              return DropdownMenuItem(
                                value: partner.id,
                                child: Text('${partner.fullName} (${partner.phone})', overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: saving
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      selectedPartnerId = value;
                                    });
                                  },
                          ),
                          const SizedBox(height: 18),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_month),
                            label: Text('Date: ${DateFormat('dd/MM/yyyy').format(selectedDate)}'),
                            onPressed: saving
                                ? null
                                : () async {
                                    final date = await showDatePicker(
                                      context: context,
                                      initialDate: selectedDate,
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2100),
                                    );

                                    if (date != null) {
                                      setDialogState(() {
                                        selectedDate = date;
                                      });
                                    }
                                  },
                          ),
                        ],
                      );
                    },
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: saving ? null : () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (selectedPartnerId == null) return;

                            final newDate = DateFormat('yyyy-MM-dd').format(selectedDate);

                            final oldDate = DateTime.tryParse(delivery.scheduledDate);

                            final dateChanged = oldDate == null || DateFormat('yyyy-MM-dd').format(oldDate) != newDate;

                            final partnerChanged = selectedPartnerId != delivery.assignedTo;

                            if (!partnerChanged && !dateChanged) {
                              Navigator.pop(dialogContext);
                              return;
                            }

                            setDialogState(() => saving = true);

                            try {
                              await context.read<DeliveriesCubit>().assignDelivery(
                                delivery.id,
                                assignedTo: partnerChanged ? selectedPartnerId : null,
                                scheduledDate: dateChanged ? newDate : null,
                              );

                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                            } catch (_) {
                              if (dialogContext.mounted) {
                                setDialogState(() => saving = false);
                              }
                            }
                          },
                    child: saving
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Save changes'),
                  ),
                ],
              );
            },
          ),
        );
      },
    );

    await staffCubit.close();
  }

  Future<void> _showProofDialog(BuildContext context, DeliveryModel delivery) async {
    final cubit = context.read<DeliveriesCubit>();

    await cubit.loadDeliveryProof(delivery.id);

    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: AlertDialog(
          title: Text('Delivery proof - ${delivery.courierCode}'),
          content: SizedBox(
            width: 500,
            child: BlocBuilder<DeliveriesCubit, DeliveriesState>(
              builder: (context, state) {
                if (state.proofStatus == ProofStatus.loading) {
                  return const SizedBox(height: 150, child: Center(child: CircularProgressIndicator()));
                }

                if (state.proofStatus == ProofStatus.error) {
                  return Text(state.proofError ?? 'Unable to load delivery proof');
                }

                final proof = state.proof;
                final signature = state.signature;

                if (proof == null || signature == null) {
                  return const Text('Delivery proof not available.');
                }

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _proofDetail('Scanned ITS ID', proof.scannedItsId),
                      _proofDetail('Latitude', proof.latitude),
                      _proofDetail('Longitude', proof.longitude),
                      _proofDetail('Recorded at', _formatDateTime(proof.recordedAt)),
                      const SizedBox(height: 20),
                      const Text('Customer signature', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        height: 180,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9F9),
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Image.memory(
                          signature,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(child: Text('Unable to display signature')),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        ),
      ),
    );
  }

  Widget _proofDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value.isEmpty ? '-' : value)),
        ],
      ),
    );
  }

  String _formatDateTime(String value) {
    final date = DateTime.tryParse(value);

    if (date == null) return value;

    return DateFormat('dd/MM/yyyy hh:mm a').format(date.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => context.read<DeliveriesCubit>().loadDeliveries(),
            icon: const Icon(Icons.refresh),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () async {
                final created = await showDialog<bool>(
                  context: context,
                  builder: (_) =>
                      BlocProvider.value(value: context.read<DeliveriesCubit>(), child: const CreateDeliveryDialog()),
                );

                if (created == true && context.mounted) {
                  context.read<DeliveriesCubit>().loadDeliveries();
                }
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Create delivery'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final search = TextField(
                  controller: searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search courier code, household or partner',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    setState(() => searchQuery = value.trim());
                  },
                );

                final filter = DropdownButtonFormField<String>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'ALL', child: Text('All statuses')),
                    DropdownMenuItem(value: 'PENDING', child: Text('Pending')),
                    DropdownMenuItem(value: 'DELIVERED', child: Text('Delivered')),
                    DropdownMenuItem(value: 'FAILED', child: Text('Failed')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedStatus = value);
                    }
                  },
                );

                if (constraints.maxWidth < 600) {
                  return Column(children: [search, const SizedBox(height: 12), filter]);
                }

                return Row(
                  children: [
                    Expanded(child: search),
                    const SizedBox(width: 12),
                    SizedBox(width: 180, child: filter),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            Expanded(
              child: BlocBuilder<DeliveriesCubit, DeliveriesState>(
                builder: (context, state) {
                  if (state.status == DeliveriesStatus.loading && state.deliveries.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.status == DeliveriesStatus.error && state.deliveries.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(state.error ?? 'Failed to load deliveries'),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => context.read<DeliveriesCubit>().loadDeliveries(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  final deliveries = filterDeliveries(state.deliveries);

                  if (deliveries.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.local_shipping_outlined, size: 42, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text('No deliveries found', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            'Try changing your search or status filter.',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () => context.read<DeliveriesCubit>().loadDeliveries(),
                    child: ListView.separated(
                      itemCount: deliveries.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final delivery = deliveries[index];

                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _showDetails(context, delivery),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          delivery.courierCode,
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                      _StatusChip(status: delivery.status),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.home_outlined, size: 18, color: Colors.grey.shade600),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              delivery.householdName,
                                              style: const TextStyle(fontWeight: FontWeight.w600),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              delivery.address,
                                              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 18,
                                    runSpacing: 8,
                                    children: [
                                      _metaItem(Icons.person_outline, delivery.deliveryPartnerName),
                                      _metaItem(Icons.calendar_today_outlined, _formatDate(delivery.scheduledDate)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaItem(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.grey.shade600),
        const SizedBox(width: 6),
        Text(value.isEmpty ? '-' : value, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
      ],
    );
  }

  String _formatDate(String value) {
    if (value.isEmpty) return '-';

    final date = DateTime.tryParse(value);
    if (date == null) return value;

    return DateFormat('dd/MM/yyyy').format(date);
  }

  void _showDetails(BuildContext context, DeliveryModel delivery) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delivery ${delivery.courierCode}'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detail('Status', delivery.status),
                _detail('Household', delivery.householdName),
                _detail('Contact', delivery.contactNumber),
                _detail('Address', delivery.address),
                _detail('Area', delivery.area ?? '-'),
                _detail('City', delivery.city ?? '-'),
                _detail('Postal code', delivery.postalCode ?? '-'),
                _detail('Delivery partner', delivery.deliveryPartnerName),
                _detail('Partner phone', delivery.deliveryPartnerPhone),
                _detail('Scheduled date', _formatDate(delivery.scheduledDate)),
                _detail('Failure reason', delivery.failureReason ?? '-'),
                _detail('Completed at', delivery.completedAt ?? '-'),
              ],
            ),
          ),
        ),
        actions: [
          if (delivery.status == 'PENDING')
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showAssignmentDialog(context, delivery);
              },
              child: const Text('Reassign'),
            ),
          if (delivery.status == 'DELIVERED')
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                _showProofDialog(context, delivery);
              },
              icon: const Icon(Icons.receipt_long),
              label: const Text('View proof'),
            ),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value.isEmpty ? '-' : value)),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'DELIVERED' => ('Delivered', const Color(0xFF23845D)),
      'FAILED' => ('Failed', const Color(0xFFC34F4F)),
      _ => ('Pending', const Color(0xFFC28A32)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(7)),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
