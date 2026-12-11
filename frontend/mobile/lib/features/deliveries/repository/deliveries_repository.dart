import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:mobile/core/database/app_database.dart';
import 'package:mobile/features/deliveries/models/delivery_location_model.dart';
import 'package:uuid/uuid.dart';

import '../models/delivery_model.dart';
import '../services/deliveries_service.dart';

class DeliveriesRepository {
  final DeliveriesService service;
  final AppDatabase database;

  final Uuid _uuid = const Uuid();

  bool _isSyncing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  final StreamController<void> _syncChanges = StreamController<void>.broadcast();

  Stream<void> get syncChanges => _syncChanges.stream;

  DeliveriesRepository(this.service, this.database);

  Future<List<DeliveryModel>> getDeliveries() async {
    try {
      final data = await service.getDeliveries();
      final List items = data is List ? data : data['deliveries'];

      final jsonItems = items.map((item) => Map<String, dynamic>.from(item)).toList();

      await _applyPendingStatuses(jsonItems);

      await database.transaction(() async {
        await database.delete(database.cachedDeliveries).go();

        await database.batch((batch) {
          batch.insertAll(
            database.cachedDeliveries,
            jsonItems.map((json) {
              return CachedDeliveriesCompanion.insert(
                id: json['id'].toString(),
                data: jsonEncode(json),
                cachedAt: DateTime.now().millisecondsSinceEpoch,
              );
            }).toList(),
          );
        });
      });

      return jsonItems.map(DeliveryModel.fromJson).toList();
    } catch (_) {
      final cached = await database.select(database.cachedDeliveries).get();

      if (cached.isEmpty) rethrow;

      return cached.map((item) => DeliveryModel.fromJson(jsonDecode(item.data) as Map<String, dynamic>)).toList();
    }
  }

  Future<DeliveryModel> getDeliveryById(String id) async {
    try {
      final data = Map<String, dynamic>.from(await service.getDeliveryById(id));

      await _applyPendingStatus(data);
      await _cacheDelivery(data);

      return DeliveryModel.fromJson(data);
    } catch (_) {
      final cached = await (database.select(
        database.cachedDeliveries,
      )..where((row) => row.id.equals(id))).getSingleOrNull();

      if (cached == null) rethrow;

      return DeliveryModel.fromJson(jsonDecode(cached.data) as Map<String, dynamic>);
    }
  }

  Future<DeliveryLocationModel> captureLocation() {
    return service.captureLocation();
  }

  Future<Map<String, dynamic>> markDelivered({
    required String deliveryId,
    required String qrToken,
    required String scannedItsId,
    required List<int> signatureBytes,
    required DeliveryLocationModel location,
  }) async {
    final operationId = _uuid.v4();

    final payload = <String, dynamic>{
      'operationId': operationId,
      'deliveryId': deliveryId,
      'qrToken': qrToken,
      'operationType': 'MARK_DELIVERED',
      'scannedItsId': scannedItsId,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'recordedAt': location.recordedAt,
      '_signatureBytesBase64': base64Encode(signatureBytes),
    };

    await _queueOperation(operationId, deliveryId, payload);

    return _tryImmediateSync(operationId);
  }

  Future<Map<String, dynamic>> markFailed({
    required String deliveryId,
    required String failureReason,
    required DeliveryLocationModel location,
  }) async {
    final operationId = _uuid.v4();

    final payload = <String, dynamic>{
      'operationId': operationId,
      'deliveryId': deliveryId,
      'operationType': 'MARK_FAILED',
      'failureReason': failureReason,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'recordedAt': location.recordedAt,
    };

    await _queueOperation(operationId, deliveryId, payload);

    return _tryImmediateSync(operationId);
  }

  Future<Map<String, dynamic>> _tryImmediateSync(String operationId) async {
    await syncPendingOperations();

    final operation = await (database.select(
      database.pendingOperations,
    )..where((row) => row.operationId.equals(operationId))).getSingleOrNull();

    if (operation == null) {
      return {'success': true, 'queued': false, 'operationId': operationId};
    }

    if (operation.status == 'FAILED') {
      throw Exception(operation.lastError ?? 'The server rejected this delivery operation.');
    }

    return {'success': true, 'queued': true, 'operationId': operationId};
  }

  Future<void> _queueOperation(String operationId, String deliveryId, Map<String, dynamic> payload) async {
    await database.transaction(() async {
      await database
          .into(database.pendingOperations)
          .insert(
            PendingOperationsCompanion.insert(
              operationId: operationId,
              deliveryId: deliveryId,
              payload: jsonEncode(payload),
              createdAt: DateTime.now().millisecondsSinceEpoch,
            ),
          );

      final status = payload['operationType'] == 'MARK_DELIVERED' ? 'DELIVERED' : 'FAILED';

      await _updateCachedStatus(deliveryId, status);
    });
  }

  Future<void> _updateCachedStatus(String deliveryId, String status) async {
    final cached = await (database.select(
      database.cachedDeliveries,
    )..where((row) => row.id.equals(deliveryId))).getSingleOrNull();

    if (cached == null) return;

    final json = jsonDecode(cached.data) as Map<String, dynamic>;

    json['status'] = status;
    json['_syncStatus'] = 'PENDING';

    await (database.update(database.cachedDeliveries)..where((row) => row.id.equals(deliveryId))).write(
      CachedDeliveriesCompanion(data: Value(jsonEncode(json)), cachedAt: Value(DateTime.now().millisecondsSinceEpoch)),
    );
  }

  Future<void> _cacheDelivery(Map<String, dynamic> json) async {
    await database
        .into(database.cachedDeliveries)
        .insertOnConflictUpdate(
          CachedDeliveriesCompanion.insert(
            id: json['id'].toString(),
            data: jsonEncode(json),
            cachedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }

  Future<void> _applyPendingStatuses(List<Map<String, dynamic>> items) async {
    final operations = await (database.select(
      database.pendingOperations,
    )..where((row) => row.status.isIn(['PENDING', 'SYNCING', 'FAILED']))).get();

    final statuses = <String, Map<String, dynamic>>{};

    for (final operation in operations) {
      final payload = jsonDecode(operation.payload) as Map<String, dynamic>;

      statuses[operation.deliveryId] = {
        'operationStatus': operation.status,
        'deliveryStatus': payload['operationType'] == 'MARK_DELIVERED' ? 'DELIVERED' : 'FAILED',
      };
    }

    for (final item in items) {
      final operation = statuses[item['id'].toString()];

      if (operation == null) continue;

      final operationStatus = operation['operationStatus'];

      item['_syncStatus'] = operationStatus;

      if (operationStatus == 'PENDING' || operationStatus == 'SYNCING') {
        item['status'] = operation['deliveryStatus'];
      }
    }
  }

  Future<void> _applyPendingStatus(Map<String, dynamic> item) async {
    await _applyPendingStatuses([item]);
  }

  bool _isPermanentFailure(Object error) {
    if (error is! DioException) return false;

    final code = error.response?.statusCode;

    return code != null && code >= 400 && code < 500 && code != 408 && code != 429;
  }

  Future<bool> syncPendingOperations() async {
    if (_isSyncing) return false;

    _isSyncing = true;
    bool shouldNotify = false;

    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final staleBefore = now - const Duration(minutes: 10).inMilliseconds;

      final pending = await database.transaction(() async {
        await (database.update(database.pendingOperations)..where(
              (row) =>
                  row.status.equals('SYNCING') & (row.lockedAt.isNull() | row.lockedAt.isSmallerThanValue(staleBefore)),
            ))
            .write(PendingOperationsCompanion(status: const Value('PENDING'), lockedAt: const Value(null)));

        final rows =
            await (database.select(database.pendingOperations)
                  ..where((row) => row.status.equals('PENDING'))
                  ..orderBy([(row) => OrderingTerm.asc(row.createdAt)]))
                .get();

        final claimed = [];

        for (final row in rows) {
          final updated =
              await (database.update(database.pendingOperations)
                    ..where((item) => item.operationId.equals(row.operationId) & item.status.equals('PENDING')))
                  .write(PendingOperationsCompanion(status: const Value('SYNCING'), lockedAt: Value(now)));

          if (updated > 0) {
            claimed.add(row);
          }
        }

        return claimed;
      });

      shouldNotify = pending.isNotEmpty;

      for (final operation in pending) {
        try {
          final payload = jsonDecode(operation.payload) as Map<String, dynamic>;

          final encodedSignature = payload['_signatureBytesBase64'];

          if (encodedSignature != null) {
            final bytes = base64Decode(encodedSignature as String);
            final signaturePath = await service.uploadSignature(bytes);

            payload
              ..remove('_signatureBytesBase64')
              ..['signaturePath'] = signaturePath;

            await (database.update(database.pendingOperations)
                  ..where((row) => row.operationId.equals(operation.operationId)))
                .write(PendingOperationsCompanion(payload: Value(jsonEncode(payload))));
          }

          await service.syncQueuedOperation(payload);

          await database.transaction(() async {
            await _markCachedSynced(operation.deliveryId);

            await (database.delete(
              database.pendingOperations,
            )..where((row) => row.operationId.equals(operation.operationId))).go();
          });
        } catch (error) {
          final permanent = _isPermanentFailure(error);

          await (database.update(
            database.pendingOperations,
          )..where((row) => row.operationId.equals(operation.operationId))).write(
            PendingOperationsCompanion(
              attempts: Value(operation.attempts + 1),
              status: Value(permanent ? 'FAILED' : 'PENDING'),
              lockedAt: const Value(null),
              lastError: Value(error.toString()),
            ),
          );

          if (!permanent) {
            await (database.update(database.pendingOperations)..where((row) => row.status.equals('SYNCING'))).write(
              PendingOperationsCompanion(status: const Value('PENDING'), lockedAt: const Value(null)),
            );

            return false;
          }
        }
      }

      return true;
    } finally {
      _isSyncing = false;

      if (shouldNotify && !_syncChanges.isClosed) {
        _syncChanges.add(null);
      }
    }
  }

  Future<void> _markCachedSynced(String deliveryId) async {
    final cached = await (database.select(
      database.cachedDeliveries,
    )..where((row) => row.id.equals(deliveryId))).getSingleOrNull();

    if (cached == null) return;

    final json = jsonDecode(cached.data) as Map<String, dynamic>;
    json.remove('_syncStatus');

    await (database.update(database.cachedDeliveries)..where((row) => row.id.equals(deliveryId))).write(
      CachedDeliveriesCompanion(data: Value(jsonEncode(json)), cachedAt: Value(DateTime.now().millisecondsSinceEpoch)),
    );
  }

  void startAutoSync() {
    _connectivitySubscription ??= Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        unawaited(syncPendingOperations());
      }
    });

    unawaited(_checkInitialConnectivity());
  }

  Future<void> _checkInitialConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();

      if (results.any((result) => result != ConnectivityResult.none)) {
        await syncPendingOperations();
      }
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    await _syncChanges.close();
  }

  Future<bool> retryFailedOperation(String deliveryId) async {
    await (database.update(
      database.pendingOperations,
    )..where((row) => row.deliveryId.equals(deliveryId) & row.status.equals('FAILED'))).write(
      PendingOperationsCompanion(
        status: const Value('PENDING'),
        lockedAt: const Value(null),
        lastError: const Value(null),
      ),
    );

    await syncPendingOperations();

    final failedOperation = await (database.select(
      database.pendingOperations,
    )..where((row) => row.deliveryId.equals(deliveryId) & row.status.equals('FAILED'))).getSingleOrNull();

    return failedOperation == null;
  }

  Future<String> getExpectedHouseholdQrToken(String deliveryId) async {
    final cached = await (database.select(
      database.cachedDeliveries,
    )..where((row) => row.id.equals(deliveryId))).getSingleOrNull();

    if (cached != null) {
      final json = jsonDecode(cached.data) as Map<String, dynamic>;
      final household = json['household'] as Map<String, dynamic>?;

      final token = household?['qrToken']?.toString();

      if (token != null && token.isNotEmpty) {
        return token;
      }
    }

    try {
      final json = Map<String, dynamic>.from(await service.getDeliveryById(deliveryId));

      final household = json['household'] as Map<String, dynamic>?;
      final token = household?['qrToken']?.toString();

      if (token == null || token.isEmpty) {
        throw Exception('Household QR information is unavailable for this delivery.');
      }

      await _applyPendingStatus(json);
      await _cacheDelivery(json);

      return token;
    } catch (_) {
      throw Exception(
        'Household QR information is not available offline. '
        'Connect to the internet and refresh your deliveries first.',
      );
    }
  }
}
