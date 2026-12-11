import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:mobile/injection_container.dart';
import 'package:mobile/features/deliveries/repository/deliveries_repository.dart';

class SyncLifecycleHandler extends StatefulWidget {
  final Widget child;

  const SyncLifecycleHandler({super.key, required this.child});

  @override
  State<SyncLifecycleHandler> createState() => _SyncLifecycleHandlerState();
}

class _SyncLifecycleHandlerState extends State<SyncLifecycleHandler> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(sl<DeliveriesRepository>().syncPendingOperations());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
