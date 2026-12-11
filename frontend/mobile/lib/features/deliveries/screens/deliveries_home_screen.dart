import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

import 'package:mobile/features/authentication/bloc/logout/logout_state.dart';
import 'package:mobile/features/authentication/bloc/session/session_cubit.dart';
import 'package:mobile/features/authentication/bloc/logout/logout_cubit.dart';
import 'package:mobile/features/deliveries/bloc/deliveries_home/deliveries_home_state.dart';
import 'package:mobile/features/deliveries/screens/delivery_details_screen.dart';

import '../../../injection_container.dart';
import '../bloc/deliveries_home/deliveries_home_cubit.dart';
import '../models/delivery_model.dart';
import '../repository/deliveries_repository.dart';
import 'delivery_map_screen.dart';
import 'day_end_summary_screen.dart';

class DeliveriesHomeScreen extends StatefulWidget {
  const DeliveriesHomeScreen({super.key});

  @override
  State<DeliveriesHomeScreen> createState() => _DeliveriesHomeScreenState();
}

class _DeliveriesHomeScreenState extends State<DeliveriesHomeScreen> {
  final searchController = TextEditingController();
  final searchFocusNode = FocusNode();

  String selectedFilter = 'ALL';
  bool hasSearchText = false;

  Position? currentPosition;

  @override
  void initState() {
    super.initState();
    _loadCurrentLocation();
  }

  @override
  void dispose() {
    searchController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      if (!mounted) return;

      setState(() {
        currentPosition = position;
      });
    } catch (_) {}
  }

  List<DeliveryModel> filterDeliveries(List<DeliveryModel> deliveries) {
    final query = searchController.text.toLowerCase();

    return deliveries.where((delivery) {
      final matchesSearch =
          delivery.householdName.toLowerCase().contains(query) ||
          delivery.courierCode.toLowerCase().contains(query) ||
          delivery.address.toLowerCase().contains(query);

      final matchesStatus = selectedFilter == 'ALL' || delivery.status == selectedFilter;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTime? _scheduledDate(DeliveryModel delivery) {
    final value = delivery.scheduledDate.trim();

    if (value.isEmpty || value.length < 10) return null;

    return DateTime.tryParse(value.substring(0, 10));
  }

  double? _distanceFromPartner(DeliveryModel delivery) {
    final position = currentPosition;
    final latitude = delivery.latitude;
    final longitude = delivery.longitude;

    if (position == null || latitude == null || longitude == null) {
      return null;
    }

    if (latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180 || (latitude == 0 && longitude == 0)) {
      return null;
    }

    return Geolocator.distanceBetween(position.latitude, position.longitude, latitude, longitude);
  }

  Map<String, List<DeliveryModel>> _groupDeliveries(List<DeliveryModel> deliveries) {
    final today = _dateOnly(DateTime.now());

    final todayDeliveries = <DeliveryModel>[];
    final upcoming = <DeliveryModel>[];

    for (final delivery in deliveries) {
      final date = _scheduledDate(delivery);

      if (date == null) continue;

      final deliveryDate = _dateOnly(date);

      if (deliveryDate.isAtSameMomentAs(today)) {
        todayDeliveries.add(delivery);
      } else if (deliveryDate.isAfter(today)) {
        upcoming.add(delivery);
      }
    }

    if (currentPosition != null) {
      todayDeliveries.sort((a, b) {
        final distanceA = _distanceFromPartner(a);
        final distanceB = _distanceFromPartner(b);

        if (distanceA == null && distanceB == null) return 0;
        if (distanceA == null) return 1;
        if (distanceB == null) return -1;

        return distanceA.compareTo(distanceB);
      });
    }

    upcoming.sort((a, b) {
      final dateA = _scheduledDate(a)!;
      final dateB = _scheduledDate(b)!;
      return dateA.compareTo(dateB);
    });

    final nextThree = upcoming.take(3).toList();

    return {"Today's Deliveries": todayDeliveries, 'Upcoming Deliveries': nextThree};
  }

  String _distanceLabel(DeliveryModel delivery) {
    final distance = _distanceFromPartner(delivery);

    if (distance == null) return 'Distance unavailable';

    final kilometres = distance / 1000;

    return '${kilometres.toStringAsFixed(2)} km away';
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

  Widget syncStatusIndicator(String? status) {
    if (status == null) return const SizedBox.shrink();

    final Color color;
    final String label;
    final IconData icon;

    switch (status) {
      case 'SYNCED':
        color = Colors.green;
        label = 'Synced';
        icon = Icons.cloud_done;
        break;
      case 'PENDING':
        color = Colors.orange;
        label = 'Pending sync';
        icon = Icons.cloud_upload_outlined;
        break;
      case 'SYNCING':
        color = Colors.blue;
        label = 'Syncing';
        icon = Icons.sync;
        break;
      case 'FAILED':
        color = Colors.red;
        label = 'Sync failed';
        icon = Icons.cloud_off;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<void> retrySync(BuildContext context, DeliveryModel delivery) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final synced = await sl<DeliveriesRepository>().retryFailedOperation(delivery.id);

      if (!context.mounted) return;

      await context.read<DeliveriesHomeCubit>().loadDeliveries();

      if (!context.mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text(synced ? 'Sync completed successfully.' : 'Sync could not complete. It will be retried later.'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      messenger.showSnackBar(SnackBar(content: Text('Retry failed: $error')));
    }
  }

  void dismissSearchKeyboard() {
    if (searchFocusNode.hasFocus) {
      searchFocusNode.unfocus();
    }
  }

  Widget _summary(String label, int count, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
            ),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(String title, int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 10),
      child: Row(
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Chip(label: Text('$count'), visualDensity: VisualDensity.compact),
        ],
      ),
    );
  }

  Widget _deliveryCard(BuildContext context, DeliveryModel delivery, {bool showDistance = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        title: Text(delivery.householdName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Code: ${delivery.courierCode}'),
              const SizedBox(height: 4),
              Text(delivery.address),

              if (showDistance) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: Colors.blue),
                    const SizedBox(width: 4),
                    Text(
                      _distanceLabel(delivery),
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.blue),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 8),
              Text(
                delivery.status,
                style: TextStyle(color: statusColor(delivery.status), fontWeight: FontWeight.bold),
              ),
              syncStatusIndicator(delivery.syncStatus),

              if (delivery.syncStatus == 'FAILED')
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => retrySync(context, delivery),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Retry sync'),
                  ),
                ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final completed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => DeliveryDetailsScreen(deliveryId: delivery.id)),
          );

          if (completed == true && context.mounted) {
            context.read<DeliveriesHomeCubit>().loadDeliveries();
          }
        },
      ),
    );
  }

  List<Widget> _buildGroupedDeliveryList(BuildContext context, List<DeliveryModel> deliveries) {
    final groups = _groupDeliveries(deliveries);
    final widgets = <Widget>[];

    for (final entry in groups.entries) {
      if (entry.value.isEmpty) continue;

      widgets.add(_sectionHeading(entry.key, entry.value.length));

      for (final delivery in entry.value) {
        widgets.add(_deliveryCard(context, delivery, showDistance: entry.key == "Today's Deliveries"));
      }
    }

    if (widgets.isEmpty) {
      widgets.add(
        const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: Text('No deliveries scheduled for today or upcoming.')),
        ),
      );
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DeliveriesHomeCubit>()..loadDeliveries(),
      child: Builder(
        builder: (context) {
          return BlocListener<LogoutCubit, LogoutState>(
            listener: (context, state) {
              if (state.status == LogoutStatus.success) {
                context.read<SessionCubit>().restoreSession();
              }

              if (state.status == LogoutStatus.error) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.error ?? 'Logout failed')));
              }
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: dismissSearchKeyboard,
              child: Scaffold(
                appBar: AppBar(
                  title: const Text('My Deliveries'),
                  actions: [
                    IconButton(icon: const Icon(Icons.logout), onPressed: () => context.read<LogoutCubit>().logout()),
                  ],
                ),
                body: BlocBuilder<DeliveriesHomeCubit, DeliveriesHomeState>(
                  builder: (context, state) {
                    if (state.status == DeliveryStatus.loading && state.deliveries.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (state.status == DeliveryStatus.error && state.deliveries.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Could not load deliveries.\n${state.error}', textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => context.read<DeliveriesHomeCubit>().loadDeliveries(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      );
                    }

                    final deliveries = filterDeliveries(state.deliveries);

                    final pending = state.deliveries.where((d) => d.status == 'PENDING').length;

                    final delivered = state.deliveries.where((d) => d.status == 'DELIVERED').length;

                    final failed = state.deliveries.where((d) => d.status == 'FAILED').length;

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  _summary('Total', state.deliveries.length, Colors.blue),
                                  _summary('Pending', pending, Colors.orange),
                                  _summary('Delivered', delivered, Colors.green),
                                  _summary('Failed', failed, Colors.red),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.map_outlined, size: 17),
                                      label: const Text('Map', style: TextStyle(fontSize: 18)),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => DeliveryMapScreen(
                                              deliveries: state.deliveries,
                                              onDeliveryCompleted: () {
                                                if (context.mounted) {
                                                  context.read<DeliveriesHomeCubit>().loadDeliveries();
                                                }
                                              },
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.assessment_outlined, size: 17),
                                      label: const Text('Summary', style: TextStyle(fontSize: 18)),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => DayEndSummaryScreen(deliveries: state.deliveries),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              TextField(
                                controller: searchController,
                                focusNode: searchFocusNode,
                                keyboardType: TextInputType.text,
                                textInputAction: TextInputAction.search,
                                onTapOutside: (_) => searchFocusNode.unfocus(),
                                onSubmitted: (_) => searchFocusNode.unfocus(),
                                decoration: InputDecoration(
                                  hintText: 'Search household, code or address',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: hasSearchText
                                      ? IconButton(
                                          icon: const Icon(Icons.close),
                                          tooltip: 'Clear search',
                                          onPressed: () {
                                            searchController.clear();

                                            setState(() {
                                              hasSearchText = false;
                                            });

                                            searchFocusNode.unfocus();
                                          },
                                        )
                                      : null,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                ),
                                onChanged: (value) {
                                  setState(() {
                                    hasSearchText = value.isNotEmpty;
                                  });
                                },
                              ),
                              const SizedBox(height: 5),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: ['ALL', 'PENDING', 'DELIVERED', 'FAILED'].map((filter) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(filter, style: const TextStyle(fontSize: 12)),
                                        selected: selectedFilter == filter,
                                        visualDensity: VisualDensity.compact,
                                        onSelected: (_) {
                                          setState(() {
                                            selectedFilter = filter;
                                          });
                                        },
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              const SizedBox(height: 5),
                              if (state.status == DeliveryStatus.loading) const LinearProgressIndicator(),
                              if (state.status == DeliveryStatus.error && state.error != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'Refresh failed: ${state.error!}',
                                    style: const TextStyle(color: Colors.red),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: () => context.read<DeliveriesHomeCubit>().loadDeliveries(),
                            child: deliveries.isEmpty
                                ? ListView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.all(32),
                                    children: const [
                                      SizedBox(height: 40),
                                      Center(child: Text('No matching deliveries found.')),
                                    ],
                                  )
                                : ListView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                                    children: _buildGroupedDeliveryList(context, deliveries),
                                  ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
