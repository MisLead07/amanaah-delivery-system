import 'package:admin/features/households/screens/households_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'injection_container.dart';
import 'features/authentication/bloc/logout/logout_cubit.dart';
import 'features/authentication/bloc/logout/logout_state.dart';
import 'features/authentication/bloc/session/session_cubit.dart';
import 'features/deliveries/screens/deliveries_screen.dart';
import 'features/staff/screens/staff_screen.dart';
import 'features/dashboard/screens/dashboard_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int selectedIndex = 0;

  final List<Widget> pages = const [DashboardScreen(), DeliveriesScreen(), StaffScreen(), HouseholdsScreen()];

  final List<NavigationRailDestination> destinations = const [
    NavigationRailDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: Text('Dashboard'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.local_shipping_outlined),
      selectedIcon: Icon(Icons.local_shipping),
      label: Text('Deliveries'),
    ),
    NavigationRailDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: Text('Staff')),
    NavigationRailDestination(
      icon: Icon(Icons.home_work_outlined),
      selectedIcon: Icon(Icons.home_work),
      label: Text('Households'),
    ),
  ];

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Logout')),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<LogoutCubit>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final extended = MediaQuery.sizeOf(context).width >= 1000;

    return BlocProvider(
      create: (_) => sl<LogoutCubit>(),
      child: BlocListener<LogoutCubit, LogoutState>(
        listener: (context, state) {
          if (state.status == LogoutStatus.success) {
            context.read<SessionCubit>().restoreSession();
          } else if (state.status == LogoutStatus.error) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.error ?? 'Logout failed')));
          }
        },
        child: BlocBuilder<LogoutCubit, LogoutState>(
          builder: (context, logoutState) {
            return Scaffold(
              body: Row(
                children: [
                  SizedBox(
                    width: extended ? 210 : 76,
                    child: Column(
                      children: [
                        Expanded(
                          child: NavigationRail(
                            backgroundColor: const Color(0xFFF4B43C),
                            selectedIndex: selectedIndex,
                            onDestinationSelected: logoutState.status == LogoutStatus.loading
                                ? null
                                : (index) {
                                    setState(() => selectedIndex = index);
                                  },
                            extended: extended,
                            minWidth: 76,
                            minExtendedWidth: 210,
                            groupAlignment: -0.65,
                            indicatorColor: Colors.white.withValues(alpha: 0.45),
                            leading: Padding(
                              padding: const EdgeInsets.only(top: 20),
                              child: Image.asset('assets/images/logo_web.png', height: 75, fit: BoxFit.contain),
                            ),
                            destinations: destinations,
                          ),
                        ),

                        Container(
                          width: double.infinity,
                          color: const Color(0xFFF4B43C),
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                          child: extended
                              ? TextButton(
                                  onPressed: logoutState.status == LogoutStatus.loading
                                      ? null
                                      : () => _confirmLogout(context),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.black87,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  child: logoutState.status == LogoutStatus.loading
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600)),
                                )
                              : TextButton(
                                  onPressed: logoutState.status == LogoutStatus.loading
                                      ? null
                                      : () => _confirmLogout(context),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.black87,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    minimumSize: const Size(double.infinity, 44),
                                  ),
                                  child: logoutState.status == LogoutStatus.loading
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Text('Logout', style: TextStyle(fontSize: 12)),
                                ),
                        ),
                      ],
                    ),
                  ),

                  VerticalDivider(width: 1, thickness: 1, color: Colors.black.withValues(alpha: 0.12)),
                  Expanded(
                    child: IndexedStack(index: selectedIndex, children: pages),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
