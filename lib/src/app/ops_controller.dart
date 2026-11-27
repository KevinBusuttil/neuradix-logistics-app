import 'package:flutter/foundation.dart';

import '../data/ops_api_client.dart';
import '../data/ops_database.dart';
import '../domain/models.dart';

enum OpsStage { loading, login, ready }

class OpsController extends ChangeNotifier {
  OpsController({OpsDatabase? database}) : database = database ?? OpsDatabase();

  final OpsDatabase database;
  OpsApiClient? _api;

  OpsStage stage = OpsStage.loading;
  OpsSession? session;
  OpsBootstrap? bootstrap;
  List<TransportPlanSummary> plans = const <TransportPlanSummary>[];
  List<PickListSummary> availablePicks = const <PickListSummary>[];
  List<PickListSummary> myPicks = const <PickListSummary>[];
  List<PickListSummary> checkingPicks = const <PickListSummary>[];
  List<RouteSummary> routes = const <RouteSummary>[];
  bool busy = false;
  bool online = true;
  int pendingEvents = 0;
  String error = '';
  int _eventSequence = 0;

  Future<void> initialize() async {
    await database.open();
    session = await database.loadSession();
    pendingEvents = await database.pendingEventCount();
    if (session == null) {
      stage = OpsStage.login;
      notifyListeners();
      return;
    }
    _api = OpsApiClient(baseUrl: session!.baseUrl)..restoreSession(session!);
    try {
      await refreshAll();
      stage = OpsStage.ready;
    } catch (exception) {
      error = '$exception';
      stage = OpsStage.login;
    }
    notifyListeners();
  }

  Future<void> login({
    required String baseUrl,
    required String username,
    required String password,
  }) async {
    _setBusy(true);
    try {
      _api = OpsApiClient(baseUrl: baseUrl);
      session = await _api!.login(username: username, password: password);
      await database.saveSession(session!);
      await refreshAll();
      stage = OpsStage.ready;
      error = '';
    } catch (exception) {
      error = '$exception';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> refreshAll() async {
    if (_api == null) return;
    _setBusy(true);
    try {
      bootstrap = await _api!.bootstrap();
      await _replayPendingEvents();
      final features = bootstrap!.features;
      final results = await Future.wait<Object>(<Future<Object>>[
        if (features.planning)
          _api!.getPlans()
        else
          Future.value(const <TransportPlanSummary>[]),
        if (features.picking)
          _api!.getPickQueue('available')
        else
          Future.value(const <PickListSummary>[]),
        if (features.picking)
          _api!.getPickQueue('mine')
        else
          Future.value(const <PickListSummary>[]),
        if (features.checking)
          _api!.getPickQueue('checking')
        else
          Future.value(const <PickListSummary>[]),
        if (features.loading || features.delivery)
          _api!.getRoutes()
        else
          Future.value(const <RouteSummary>[]),
      ]);
      plans = results[0] as List<TransportPlanSummary>;
      availablePicks = results[1] as List<PickListSummary>;
      myPicks = results[2] as List<PickListSummary>;
      checkingPicks = results[3] as List<PickListSummary>;
      routes = results[4] as List<RouteSummary>;
      await database.cachePickLists('available', availablePicks);
      await database.cachePickLists('mine', myPicks);
      await database.cacheRoutes(routes);
      online = true;
      error = '';
    } catch (exception) {
      availablePicks = await database.loadCachedPickLists('available');
      myPicks = await database.loadCachedPickLists('mine');
      routes = await database.loadCachedRoutes();
      online = false;
      error = 'Offline cache in use: $exception';
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  Future<PickListDetail> getPickList(String name) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    return _api!.getPickList(name);
  }

  Future<RouteDetail> getRoute(String name) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    return _api!.getRoute(name);
  }

  Future<void> claim(String name) async {
    if (_api == null) return;
    await _api!.claimPickList(name);
    await refreshAll();
  }

  Future<void> createPlan({
    required String planDate,
    required String company,
    required String sourceWarehouse,
    String notes = '',
  }) async {
    if (_api == null) return;
    await _api!.createPlan(
      planDate: planDate,
      company: company,
      sourceWarehouse: sourceWarehouse,
      notes: notes,
    );
    await refreshAll();
  }

  Future<Map<String, dynamic>> previewPlanRoutes({
    required String planName,
    String instructions = '',
  }) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    return _api!.previewPlanRoutes(
      planName: planName,
      instructions: instructions,
    );
  }

  Future<Map<String, dynamic>> applyPlanRoutes({
    required String planName,
    required List<dynamic> clusters,
    bool enhance = false,
  }) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    final result = await _api!.applyPlanRoutes(
      planName: planName,
      clusters: clusters,
      enhance: enhance,
    );
    await refreshAll();
    return result;
  }

  Future<Map<String, dynamic>> createPlanPickLists(String planName) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    final result = await _api!.createPlanPickLists(planName);
    await refreshAll();
    return result;
  }

  Future<void> scan({required String pickList, required String code}) async {
    if (_api == null) return;
    final now = DateTime.now().toUtc();
    final eventId = _newEventId('pick_scan', pickList, now);
    final deviceId = 'ops:${session?.username ?? 'anonymous'}';
    try {
      await _api!.recordScan(
        eventId: eventId,
        pickList: pickList,
        code: code,
        deviceId: deviceId,
        clientTimestamp: now.toIso8601String(),
      );
      online = true;
    } on OpsApiException catch (exception) {
      if (!exception.retryable) rethrow;
      await database.enqueueEvent(
        eventId: eventId,
        eventType: 'pick_scan',
        aggregateId: pickList,
        payload: <String, Object?>{
          'pick_list_name': pickList,
          'scanned_code': code,
          'qty': 1,
          'device_id': deviceId,
        },
      );
      pendingEvents = await database.pendingEventCount();
      online = false;
      rethrow;
    }
  }

  Future<void> finalize(String name) async {
    if (_api == null) return;
    final now = DateTime.now().toUtc();
    await _api!.finalizePickList(
      eventId: _newEventId('pick_finalize', name, now),
      name: name,
      deviceId: _deviceId,
      clientTimestamp: now.toIso8601String(),
    );
    await refreshAll();
  }

  Future<void> reviewPick({
    required String action,
    required String name,
    String notes = '',
  }) async {
    if (_api == null) return;
    final now = DateTime.now().toUtc();
    await _api!.reviewPickList(
      action: action,
      eventId: _newEventId('check_$action', name, now),
      name: name,
      notes: notes,
      deviceId: _deviceId,
      clientTimestamp: now.toIso8601String(),
    );
    await refreshAll();
  }

  Future<RouteLoadManifest> getLoadManifest(String routeName) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    return _api!.getLoadManifest(routeName);
  }

  Future<RouteLoadManifest> prepareLoadManifest(String routeName) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    await _api!.prepareLoadManifest(routeName);
    return _api!.getLoadManifest(routeName);
  }

  Future<RouteLoadManifest> runLoadAction({
    required String action,
    required String routeName,
  }) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    final now = DateTime.now().toUtc();
    await _api!.runLoadAction(
      action: action,
      eventId: _newEventId('route_$action', routeName, now),
      routeName: routeName,
      deviceId: _deviceId,
      clientTimestamp: now.toIso8601String(),
    );
    routes = await _api!.getRoutes();
    notifyListeners();
    return _api!.getLoadManifest(routeName);
  }

  Future<void> scanLoad({
    required String routeName,
    required String code,
    double qty = 1,
  }) async {
    if (_api == null) return;
    final now = DateTime.now().toUtc();
    final eventId = _newEventId('load_scan', routeName, now);
    try {
      await _api!.recordLoadScan(
        eventId: eventId,
        routeName: routeName,
        code: code,
        qty: qty,
        deviceId: _deviceId,
        clientTimestamp: now.toIso8601String(),
      );
      online = true;
    } on OpsApiException catch (exception) {
      if (!exception.retryable) rethrow;
      await database.enqueueEvent(
        eventId: eventId,
        eventType: 'load_scan',
        aggregateId: routeName,
        payload: <String, Object?>{
          'route_name': routeName,
          'scanned_code': code,
          'qty': qty,
          'device_id': _deviceId,
        },
      );
      pendingEvents = await database.pendingEventCount();
      online = false;
      rethrow;
    }
    notifyListeners();
  }

  String newDeliveryEventId(String routeName, String stopName) {
    return _newEventId(
      'proof_of_delivery',
      '$routeName:$stopName',
      DateTime.now().toUtc(),
    );
  }

  Future<Map<String, dynamic>> submitProofOfDelivery({
    required String eventId,
    required String routeName,
    required String stopName,
    required String recipientName,
    required String signatureBase64,
    String deliveryResult = 'Delivered',
    List<Map<String, dynamic>> deliveredQuantities = const [],
    String failureReason = '',
    String photoBase64 = '',
    double? latitude,
    double? longitude,
    double collectionAmount = 0,
    String collectionMode = '',
    String collectionReference = '',
    String notes = '',
  }) async {
    if (_api == null) throw const OpsApiException('No backend session.');
    final now = DateTime.now().toUtc();
    final eventPayload = <String, Object?>{
      'route_name': routeName,
      'stop_name': stopName,
      'recipient_name': recipientName,
      'signature_base64': signatureBase64,
      'delivery_result': deliveryResult,
      'delivered_quantities': deliveredQuantities,
      'failure_reason': failureReason,
      'photo_base64': photoBase64,
      'latitude': latitude,
      'longitude': longitude,
      'collection_amount': collectionAmount,
      'collection_mode': collectionMode,
      'collection_reference': collectionReference,
      'notes': notes,
      'device_id': _deviceId,
    };
    try {
      final response = await _api!.submitProofOfDelivery(
        eventId: eventId,
        routeName: routeName,
        stopName: stopName,
        recipientName: recipientName,
        signatureBase64: signatureBase64,
        deliveryResult: deliveryResult,
        deliveredQuantities: deliveredQuantities,
        failureReason: failureReason,
        photoBase64: photoBase64,
        latitude: latitude,
        longitude: longitude,
        collectionAmount: collectionAmount,
        collectionMode: collectionMode,
        collectionReference: collectionReference,
        notes: notes,
        deviceId: _deviceId,
        clientTimestamp: now.toIso8601String(),
      );
      routes = await _api!.getRoutes();
      online = true;
      notifyListeners();
      return response;
    } on OpsApiException catch (exception) {
      if (!exception.retryable) rethrow;
      await database.enqueueEvent(
        eventId: eventId,
        eventType: 'proof_of_delivery',
        aggregateId: '$routeName:$stopName',
        payload: eventPayload,
      );
      pendingEvents = await database.pendingEventCount();
      online = false;
      notifyListeners();
      return <String, dynamic>{'event_id': eventId, 'status': 'queued'};
    }
  }

  Future<void> logout() async {
    await database.clearSession();
    session = null;
    bootstrap = null;
    _api = null;
    stage = OpsStage.login;
    error = '';
    notifyListeners();
  }

  void clearError() {
    error = '';
    notifyListeners();
  }

  void _setBusy(bool value) {
    busy = value;
    notifyListeners();
  }

  String _newEventId(String eventType, String aggregateId, DateTime timestamp) {
    _eventSequence += 1;
    return '$eventType:$aggregateId:${timestamp.microsecondsSinceEpoch}:$_eventSequence';
  }

  String get _deviceId => 'ops:${session?.username ?? 'anonymous'}';

  Future<void> _replayPendingEvents() async {
    if (_api == null) return;
    final events = await database.loadPendingEvents();
    if (events.isEmpty) {
      pendingEvents = 0;
      return;
    }
    try {
      final response = await _api!.pushEventBatch(events);
      final results = (response['results'] as List?) ?? const <dynamic>[];
      for (final dynamic rawResult in results) {
        final result = Map<String, dynamic>.from(rawResult as Map);
        final eventId = '${result['event_id'] ?? ''}';
        final status = '${result['status'] ?? ''}';
        if (status == 'accepted' || status == 'duplicate') {
          await database.markEventSynced(eventId);
        } else if (status == 'rejected') {
          await database.markEventRejected(
            eventId,
            '${result['error'] ?? 'Rejected by backend.'}',
          );
        }
      }
    } catch (exception) {
      for (final event in events) {
        await database.recordReplayFailure(event.eventId, '$exception');
      }
      rethrow;
    } finally {
      pendingEvents = await database.pendingEventCount();
    }
  }
}
