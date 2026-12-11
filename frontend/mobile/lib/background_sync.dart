import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'core/database/app_database.dart';
import 'core/network/api_client.dart';
import 'core/storage/secure_storage_service.dart';
import 'features/deliveries/repository/deliveries_repository.dart';
import 'features/deliveries/services/deliveries_service.dart';

const deliverySyncTask = 'adsDeliverySync';
const deliverySyncUniqueName = 'adsDeliveryPeriodicSync';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != deliverySyncTask) return true;

    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();

    final database = AppDatabase();

    try {
      final storage = SecureStorageService();
      final api = ApiClient(storage);
      final service = DeliveriesService(api);
      final repository = DeliveriesRepository(service, database);

      return await repository.syncPendingOperations();
    } catch (_) {
      return false;
    } finally {
      await database.close();
    }
  });
}

Future<void> initializeBackgroundSync() async {
  await Workmanager().initialize(callbackDispatcher);

  await Workmanager().registerPeriodicTask(
    deliverySyncUniqueName,
    deliverySyncTask,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    backoffPolicy: BackoffPolicy.exponential,
    backoffPolicyDelay: const Duration(minutes: 1),
  );
}
