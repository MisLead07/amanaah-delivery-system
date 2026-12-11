import 'package:admin/features/households/bloc/household_cubit.dart';
import 'package:admin/features/households/bloc/household_state.dart';
import 'package:admin/features/households/models/household_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../injection_container.dart';
import '../../staff/bloc/staff_cubit.dart';
import '../../staff/bloc/staff_state.dart';
import '../bloc/deliveries_cubit.dart';

class CreateDeliveryDialog extends StatefulWidget {
  const CreateDeliveryDialog({super.key});

  @override
  State<CreateDeliveryDialog> createState() => _CreateDeliveryDialogState();
}

class _CreateDeliveryDialogState extends State<CreateDeliveryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _courierController = TextEditingController();

  late final HouseholdCubit _householdCubit;
  late final StaffCubit _staffCubit;

  HouseholdModel? _household;
  String? _partnerId;

  DateTime _scheduledDate = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    _householdCubit = sl<HouseholdCubit>()..loadHouseholds();
    _staffCubit = sl<StaffCubit>()..loadPartners();
  }

  @override
  void dispose() {
    _courierController.dispose();
    _householdCubit.close();
    _staffCubit.close();
    super.dispose();
  }

  String _householdLabel(HouseholdModel household) {
    return '${household.householdName} - ${household.contactNumber}';
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null) {
      setState(() => _scheduledDate = date);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_household == null || _partnerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select a household and delivery partner')));
      return;
    }

    setState(() => _saving = true);

    try {
      await context.read<DeliveriesCubit>().createDelivery(
        courierCode: _courierController.text.trim(),
        householdId: _household!.id,
        assignedTo: _partnerId!,
        scheduledDate: DateFormat('yyyy-MM-dd').format(_scheduledDate),
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to create delivery: $e')));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _buildHouseholdSelector(HouseholdState state) {
    if (state.status == HouseholdStatus.loading) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text('Household'), SizedBox(height: 8), LinearProgressIndicator()],
      );
    }

    if (state.status == HouseholdStatus.error) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(state.error ?? 'Unable to load households', style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _householdCubit.loadHouseholds(),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry loading households'),
          ),
        ],
      );
    }

    if (state.households.isEmpty) {
      return const Text('No households available. Please add households first.', style: TextStyle(color: Colors.red));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Autocomplete<HouseholdModel>(
          displayStringForOption: _householdLabel,
          optionsBuilder: (textEditingValue) {
            final query = textEditingValue.text.trim().toLowerCase();

            if (query.isEmpty) {
              return state.households;
            }

            return state.households.where((household) {
              return household.householdName.toLowerCase().contains(query) ||
                  household.contactNumber.toLowerCase().contains(query) ||
                  household.address.toLowerCase().contains(query);
            });
          },
          onSelected: (household) {
            setState(() {
              _household = household;
            });
          },
          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              enabled: !_saving,
              decoration: InputDecoration(
                labelText: 'Search and select household',
                hintText: 'Name, contact number or address',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          controller.clear();
                          setState(() => _household = null);
                          focusNode.requestFocus();
                        },
                      )
                    : const Icon(Icons.arrow_drop_down),
                border: const OutlineInputBorder(),
              ),
              validator: (_) {
                if (_household == null) {
                  return 'Please select a household from the suggestions';
                }
                return null;
              },
              onChanged: (_) {
                if (_household != null) {
                  setState(() => _household = null);
                }
              },
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240, maxWidth: 440),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final household = options.elementAt(index);

                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.home_outlined),
                        title: Text(household.householdName, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          '${household.contactNumber} • ${household.address}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => onSelected(household),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),

        if (_household != null) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_household!.householdName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(_household!.address),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _householdCubit),
        BlocProvider.value(value: _staffCubit),
      ],
      child: AlertDialog(
        title: const Text('Create delivery'),
        content: SizedBox(
          width: 480,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: _courierController,
                    enabled: !_saving,
                    decoration: const InputDecoration(labelText: 'Courier code', border: OutlineInputBorder()),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Courier code is required';
                      }

                      if (value.trim().length > 100) {
                        return 'Maximum 100 characters';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  BlocBuilder<HouseholdCubit, HouseholdState>(
                    builder: (context, state) {
                      return _buildHouseholdSelector(state);
                    },
                  ),

                  const SizedBox(height: 16),

                  BlocBuilder<StaffCubit, StaffState>(
                    builder: (context, state) {
                      if (state.status == StaffStatus.loading) {
                        return const LinearProgressIndicator();
                      }

                      if (state.status == StaffStatus.error) {
                        return Text(state.error ?? 'Unable to load partners');
                      }

                      final partners = state.partners.where((partner) => partner.isActive).toList();

                      return DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: partners.any((p) => p.id == _partnerId) ? _partnerId : null,
                        decoration: const InputDecoration(labelText: 'Delivery partner', border: OutlineInputBorder()),
                        items: partners.map((partner) {
                          return DropdownMenuItem(
                            value: partner.id,
                            child: Text('${partner.fullName} (${partner.phone})', overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: _saving
                            ? null
                            : (value) {
                                setState(() => _partnerId = value);
                              },
                        validator: (value) {
                          if (value == null) {
                            return 'Select a delivery partner';
                          }
                          return null;
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  OutlinedButton.icon(
                    onPressed: _saving ? null : _selectDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text('Scheduled: ${DateFormat('dd/MM/yyyy').format(_scheduledDate)}'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Create delivery'),
          ),
        ],
      ),
    );
  }
}
