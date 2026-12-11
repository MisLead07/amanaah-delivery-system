import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../injection_container.dart';
import '../bloc/dashboard_cubit.dart';
import '../bloc/dashboard_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<DashboardCubit>()..loadOverview(), child: const _DashboardView());
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => context.read<DashboardCubit>().loadOverview(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          if (state.status == DashboardStatus.loading && state.stats == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.stats == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.error ?? 'Could not load dashboard.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.read<DashboardCubit>().loadOverview(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final stats = state.stats!;

          return RefreshIndicator(
            onRefresh: () => context.read<DashboardCubit>().loadOverview(),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth > 850
                        ? 4
                        : constraints.maxWidth > 500
                        ? 2
                        : 1;

                    return GridView.count(
                      crossAxisCount: columns,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: columns == 1 ? 3.2 : 1.8,
                      children: [
                        _statCard(
                          'Total Deliveries',
                          stats.totalDeliveries,
                          Icons.inventory_2_outlined,
                          const Color(0xFF4169A1),
                        ),
                        _statCard('Delivered', stats.delivered, Icons.check_circle_outline, const Color(0xFF23845D)),
                        _statCard('Failed', stats.failed, Icons.cancel_outlined, const Color(0xFFC34F4F)),
                        _statCard('Pending', stats.pending, Icons.pending_actions, const Color(0xFFC28A32)),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 24),

                _sectionCard(
                  title: 'Overall Completion Rate',
                  icon: Icons.trending_up,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${stats.completionRate.toStringAsFixed(1)}%',
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: (stats.completionRate / 100).clamp(0.0, 1.0),
                          minHeight: 9,
                          backgroundColor: Colors.grey.shade200,
                          color: const Color(0xFF23845D),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Overall Failure Breakdown',
                  icon: Icons.report_outlined,
                  child: Column(
                    children: [
                      _failureRow('Not at home', stats.failureBreakdown['notAtHome'] ?? 0),
                      _failureRow('Wrong address', stats.failureBreakdown['wrongAddress'] ?? 0),
                      _failureRow('Refused', stats.failureBreakdown['refused'] ?? 0),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                Text('Daily Delivery Report', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text(
                  'View delivery performance for a selected date.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.calendar_month, color: theme.colorScheme.primary),
                            const SizedBox(width: 12),
                            Text(
                              DateFormat('dd MMMM yyyy').format(state.selectedDate),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.edit_calendar, size: 18),
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: state.selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );

                            if (date != null && context.mounted) {
                              context.read<DashboardCubit>().selectDate(date);
                            }
                          },
                          label: const Text('Choose date'),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                if (state.dailyLoading)
                  const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.dailyError != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(state.dailyError!, style: const TextStyle(color: Colors.red)),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => context.read<DashboardCubit>().loadDailySummary(),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (state.dailySummary != null)
                  _dailyReport(state),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _dailyReport(DashboardState state) {
    final daily = state.dailySummary!;

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 700
                ? 4
                : constraints.maxWidth > 400
                ? 2
                : 1;

            return GridView.count(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: columns == 1 ? 3.2 : 1.7,
              children: [
                _statCard('Total', daily.total, Icons.inventory, const Color(0xFF4169A1)),
                _statCard('Delivered', daily.delivered, Icons.check_circle_outline, const Color(0xFF23845D)),
                _statCard('Failed', daily.failed, Icons.cancel_outlined, const Color(0xFFC34F4F)),
                _statCard('Pending', daily.pending, Icons.pending_actions, const Color(0xFFC28A32)),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _sectionCard(
          title: 'Daily Completion Rate',
          icon: Icons.trending_up,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${daily.completionRate.toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (daily.completionRate / 100).clamp(0.0, 1.0),
                  minHeight: 9,
                  backgroundColor: Colors.grey.shade200,
                  color: const Color(0xFF23845D),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionCard(
          title: 'Daily Failure Breakdown',
          icon: Icons.report_outlined,
          child: Column(
            children: [
              _failureRow('Not at home', daily.failureBreakdown['notAtHome'] ?? 0),
              _failureRow('Wrong address', daily.failureBreakdown['wrongAddress'] ?? 0),
              _failureRow('Refused', daily.failureBreakdown['refused'] ?? 0),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({required String title, required Widget child, required IconData icon}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: const Color(0xFF176B5B)),
                const SizedBox(width: 10),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }

  Widget _statCard(String title, int value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 23, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  const SizedBox(height: 5),
                  Text('$value', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _failureRow(String title, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(child: Text(title)),
          Text('$value', style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
