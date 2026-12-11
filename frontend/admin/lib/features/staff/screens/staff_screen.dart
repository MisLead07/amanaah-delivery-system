import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../injection_container.dart';
import '../bloc/staff_cubit.dart';
import '../bloc/staff_state.dart';
import '../models/delivery_partner_model.dart';

class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<StaffCubit>()..loadPartners(), child: const _StaffView());
  }
}

class _StaffView extends StatefulWidget {
  const _StaffView();

  @override
  State<_StaffView> createState() => _StaffViewState();
}

class _StaffViewState extends State<_StaffView> {
  String search = '';

  Future<void> _showCreateDialog() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final password = TextEditingController();

    final cubit = context.read<StaffCubit>();
    bool saving = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add delivery partner'),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(name, 'Full name'),
                  _field(email, 'Email', email: true),
                  _field(phone, 'Phone'),
                  _field(password, 'Password', obscure: true),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      setDialogState(() => saving = true);

                      try {
                        await cubit.createPartner(
                          fullName: name.text.trim(),
                          email: email.text.trim(),
                          phone: phone.text.trim(),
                          password: password.text,
                        );

                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                      } catch (e) {
                        if (dialogContext.mounted) {
                          setDialogState(() => saving = false);
                          ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('Failed: $e')));
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Create partner'),
            ),
          ],
        ),
      ),
    );

    name.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
  }

  Widget _field(TextEditingController controller, String label, {bool email = false, bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(
            email
                ? Icons.email_outlined
                : obscure
                ? Icons.lock_outline
                : label == 'Phone'
                ? Icons.phone_outlined
                : Icons.person_outline,
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return '$label is required';
          }
          if (email && !value.contains('@')) {
            return 'Enter a valid email';
          }
          if (!obscure && label == 'Full name' && value.trim().length < 2) {
            return 'Enter at least 2 characters';
          }
          if (obscure && value.length < 8) {
            return 'Minimum 8 characters';
          }
          return null;
        },
      ),
    );
  }

  Future<void> _toggleStatus(DeliveryPartnerModel partner) async {
    final action = partner.isActive ? 'deactivate' : 'activate';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${action[0].toUpperCase()}${action.substring(1)} partner?'),
        content: Text('Are you sure you want to $action ${partner.fullName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<StaffCubit>().updatePartnerStatus(partner.id, !partner.isActive);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update status: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => context.read<StaffCubit>().loadPartners(),
            icon: const Icon(Icons.refresh),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _showCreateDialog,
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('Add partner'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search by name, email or phone',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => search = value.toLowerCase()),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: BlocBuilder<StaffCubit, StaffState>(
                builder: (context, state) {
                  if (state.status == StaffStatus.loading && state.partners.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.status == StaffStatus.error && state.partners.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(state.error ?? 'Unable to load staff'),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => context.read<StaffCubit>().loadPartners(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    );
                  }

                  final partners = state.partners.where((partner) {
                    return partner.fullName.toLowerCase().contains(search) ||
                        partner.email.toLowerCase().contains(search) ||
                        partner.phone.toLowerCase().contains(search);
                  }).toList();

                  if (partners.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_outline, size: 42, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text('No delivery partners found', style: theme.textTheme.titleMedium),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: partners.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final partner = partners[index];

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: theme.colorScheme.primaryContainer,
                                foregroundColor: theme.colorScheme.onPrimaryContainer,
                                child: Text(
                                  partner.fullName.isEmpty ? '?' : partner.fullName[0].toUpperCase(),
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      partner.fullName,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(partner.email, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                                    const SizedBox(height: 3),
                                    Text(partner.phone, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              _StaffStatusChip(isActive: partner.isActive),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: partner.isActive ? 'Deactivate' : 'Activate',
                                onPressed: () => _toggleStatus(partner),
                                icon: Icon(
                                  partner.isActive ? Icons.block : Icons.check_circle_outline,
                                  color: partner.isActive ? Colors.red.shade400 : Colors.green.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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

class _StaffStatusChip extends StatelessWidget {
  final bool isActive;

  const _StaffStatusChip({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final color = isActive ? const Color(0xFF23845D) : Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(7)),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}
