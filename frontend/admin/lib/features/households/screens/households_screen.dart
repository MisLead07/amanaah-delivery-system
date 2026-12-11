import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../injection_container.dart';
import '../bloc/household_cubit.dart';
import '../bloc/household_state.dart';
import '../models/household_model.dart';

class HouseholdsScreen extends StatelessWidget {
  const HouseholdsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<HouseholdCubit>()..loadHouseholds(), child: const _HouseholdsView());
  }
}

class _HouseholdsView extends StatefulWidget {
  const _HouseholdsView();

  @override
  State<_HouseholdsView> createState() => _HouseholdsViewState();
}

class _HouseholdsViewState extends State<_HouseholdsView> {
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm({HouseholdModel? household}) async {
    final cubit = context.read<HouseholdCubit>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => HouseholdFormDialog(cubit: cubit, household: household),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(household == null ? 'Household added successfully' : 'Household updated successfully')),
      );
    }
  }

  void _showHouseholdQr(HouseholdModel household) {
    if (household.qrToken.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('QR token is unavailable for this household')));
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(household.householdName),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Household Verification QR'),
              const SizedBox(height: 20),
              QrImageView(
                data: household.qrToken,
                version: QrVersions.auto,
                size: 240,
                backgroundColor: Colors.white,
                errorCorrectionLevel: QrErrorCorrectLevel.H,
              ),
              const SizedBox(height: 12),
              Text(
                household.address,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 8),
              const Text(
                'This QR code is used by delivery staff to verify the household.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Households'),
            Text('Manage registered households', style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => context.read<HouseholdCubit>().loadHouseholds(search: searchController.text),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    decoration: const InputDecoration(
                      hintText: 'Search by household, contact or address',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) {
                      context.read<HouseholdCubit>().loadHouseholds(search: value);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Household'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: BlocBuilder<HouseholdCubit, HouseholdState>(
                builder: (context, state) {
                  if (state.status == HouseholdStatus.loading && state.households.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.status == HouseholdStatus.error && state.households.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(state.error ?? 'Unable to load households'),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () =>
                                context.read<HouseholdCubit>().loadHouseholds(search: searchController.text),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  if (state.households.isEmpty) {
                    return const Center(child: Text('No households found'));
                  }

                  return Column(
                    children: [
                      if (state.status == HouseholdStatus.loading) const LinearProgressIndicator(),
                      Expanded(
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListView.separated(
                            itemCount: state.households.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final household = state.households[index];

                              final hasCoordinates = household.latitude != null && household.longitude != null;

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                leading: CircleAvatar(
                                  backgroundColor: const Color(0xFFE5F1ED),
                                  foregroundColor: const Color(0xFF176B5B),
                                  child: Text(
                                    household.householdName.isNotEmpty ? household.householdName[0].toUpperCase() : '?',
                                  ),
                                ),
                                title: Text(
                                  household.householdName,
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${household.contactNumber}\n'
                                        '${household.address}'
                                        '${household.area == null ? '' : ', ${household.area}'}'
                                        '${household.city == null ? '' : ', ${household.city}'}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(
                                            hasCoordinates ? Icons.location_on : Icons.location_off,
                                            size: 15,
                                            color: hasCoordinates ? Colors.green : Colors.orange,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            hasCoordinates
                                                ? 'Location coordinates added'
                                                : 'Location coordinates missing',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: hasCoordinates ? Colors.green : Colors.orange,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                isThreeLine: true,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'View household QR',
                                      onPressed: () => _showHouseholdQr(household),
                                      icon: const Icon(Icons.qr_code_2),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit household',
                                      onPressed: () => _openForm(household: household),
                                      icon: const Icon(Icons.edit_outlined),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HouseholdFormDialog extends StatefulWidget {
  final HouseholdCubit cubit;
  final HouseholdModel? household;

  const HouseholdFormDialog({super.key, required this.cubit, this.household});

  @override
  State<HouseholdFormDialog> createState() => _HouseholdFormDialogState();
}

class _HouseholdFormDialogState extends State<HouseholdFormDialog> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController contactController;
  late final TextEditingController addressController;
  late final TextEditingController areaController;
  late final TextEditingController cityController;
  late final TextEditingController postalCodeController;
  late final TextEditingController latitudeController;
  late final TextEditingController longitudeController;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    final household = widget.household;

    nameController = TextEditingController(text: household?.householdName ?? '');
    contactController = TextEditingController(text: household?.contactNumber ?? '');
    addressController = TextEditingController(text: household?.address ?? '');
    areaController = TextEditingController(text: household?.area ?? '');
    cityController = TextEditingController(text: household?.city ?? '');
    postalCodeController = TextEditingController(text: household?.postalCode ?? '');

    latitudeController = TextEditingController(text: household?.latitude?.toString() ?? '');
    longitudeController = TextEditingController(text: household?.longitude?.toString() ?? '');
  }

  @override
  void dispose() {
    nameController.dispose();
    contactController.dispose();
    addressController.dispose();
    areaController.dispose();
    cityController.dispose();
    postalCodeController.dispose();
    latitudeController.dispose();
    longitudeController.dispose();
    super.dispose();
  }

  String? _required(String? value, String field) {
    if (value == null || value.trim().isEmpty) {
      return '$field is required';
    }

    return null;
  }

  String? _validateCoordinates(String? value, String field) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final number = double.tryParse(value.trim());

    if (number == null) {
      return 'Enter a valid number';
    }

    if (field == 'Latitude' && (number < -90 || number > 90)) {
      return 'Latitude must be between -90 and 90';
    }

    if (field == 'Longitude' && (number < -180 || number > 180)) {
      return 'Longitude must be between -180 and 180';
    }

    return null;
  }

  Future<void> _openGoogleMaps() async {
    final address = [
      addressController.text.trim(),
      areaController.text.trim(),
      cityController.text.trim(),
      postalCodeController.text.trim(),
    ].where((part) => part.isNotEmpty).join(', ');

    if (address.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter an address before opening Google Maps.')));
      return;
    }

    final uri = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address});

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to open Google Maps.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to open Google Maps: $e')));
      }
    }
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;

    final latitudeText = latitudeController.text.trim();
    final longitudeText = longitudeController.text.trim();

    if (latitudeText.isEmpty != longitudeText.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter both latitude and longitude, or leave both empty.')));
      return;
    }

    setState(() => saving = true);

    final data = {
      'householdName': nameController.text.trim(),
      'contactNumber': contactController.text.trim(),
      'address': addressController.text.trim(),
      'area': areaController.text.trim(),
      'city': cityController.text.trim(),
      'postalCode': postalCodeController.text.trim(),
      'latitude': latitudeText.isEmpty ? null : double.parse(latitudeText),
      'longitude': longitudeText.isEmpty ? null : double.parse(longitudeText),
    };

    try {
      if (widget.household == null) {
        await widget.cubit.createHousehold(data);
      } else {
        await widget.cubit.updateHousehold(widget.household!.id, data);
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => saving = false);

        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to save household: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.household != null;

    return AlertDialog(
      title: Text(editing ? 'Edit Household' : 'Add Household'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Household name'),
                  validator: (value) => _required(value, 'Household name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: contactController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Contact number'),
                  validator: (value) => _required(value, 'Contact number'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Address'),
                  validator: (value) => _required(value, 'Address'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: areaController,
                  decoration: const InputDecoration(labelText: 'Area'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: cityController,
                  decoration: const InputDecoration(labelText: 'City'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: postalCodeController,
                  decoration: const InputDecoration(labelText: 'Postal code'),
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _openGoogleMaps,
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Open address in Google Maps'),
                  ),
                ),

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 8),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Household Location', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(height: 6),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add the household GPS coordinates to enable '
                    'nearest-delivery sorting.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: latitudeController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        decoration: const InputDecoration(
                          labelText: 'Latitude',
                          hintText: 'e.g. 19.0760',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => _validateCoordinates(value, 'Latitude'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: longitudeController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        decoration: const InputDecoration(
                          labelText: 'Longitude',
                          hintText: 'e.g. 72.8777',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => _validateCoordinates(value, 'Longitude'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'In Google Maps, right-click the exact household '
                    'location and copy its coordinates into these fields.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          onPressed: saving ? null : _save,
          child: saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(editing ? 'Save Changes' : 'Create Household'),
        ),
      ],
    );
  }
}
