import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/models.dart';

class OpsApiException implements Exception {
  const OpsApiException(this.message, {this.retryable = false});
  final String message;
  final bool retryable;

  @override
  String toString() => message;
}

class OpsApiClient {
  OpsApiClient({
    required String baseUrl,
    http.Client? client,
    Duration requestTimeout = const Duration(seconds: 15),
  }) : _baseUrl = _normalize(baseUrl),
       _client = client ?? http.Client(),
       _requestTimeout = requestTimeout;

  String _baseUrl;
  final http.Client _client;
  final Duration _requestTimeout;
  String _apiKey = '';
  String _apiSecret = '';

  void restoreSession(OpsSession session) {
    _baseUrl = _normalize(session.baseUrl);
    _apiKey = session.apiKey;
    _apiSecret = session.apiSecret;
  }

  Future<OpsSession> login({
    required String username,
    required String password,
  }) async {
    final payload = await _call(
      'neuradix.api.v1.bootstrap.login',
      httpMethod: 'POST',
      authenticated: false,
      body: <String, String>{'usr': username, 'pwd': password},
    );
    final message = _message(payload);
    _apiKey = '${message['api_key'] ?? ''}';
    _apiSecret = '${message['api_secret'] ?? ''}';
    if (_apiKey.isEmpty || _apiSecret.isEmpty) {
      throw const OpsApiException(
        'The backend did not return API credentials.',
      );
    }
    return OpsSession(
      baseUrl: _baseUrl,
      username: '${message['email'] ?? message['username'] ?? username}',
      apiKey: _apiKey,
      apiSecret: _apiSecret,
    );
  }

  Future<OpsBootstrap> bootstrap() async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.bootstrap.get_bootstrap',
    );
    return OpsBootstrap.fromJson(_message(payload));
  }

  Future<List<TransportPlanSummary>> getPlans({String? planDate}) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.planning.get_plans',
      query: <String, String>{if (planDate != null) 'plan_date': planDate},
    );
    final rows = (_message(payload)['plans'] as List?) ?? const <dynamic>[];
    return rows
        .map(
          (dynamic row) => TransportPlanSummary.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList(growable: false);
  }

  Future<void> createPlan({
    required String planDate,
    required String company,
    required String sourceWarehouse,
    String notes = '',
  }) async {
    await _call(
      'neuradix_cassar_ops.api.v1.planning.create_plan',
      httpMethod: 'POST',
      body: <String, String>{
        'plan_date': planDate,
        'company': company,
        'source_warehouse': sourceWarehouse,
        'notes': notes,
      },
    );
  }

  Future<Map<String, dynamic>> previewPlanRoutes({
    required String planName,
    String instructions = '',
  }) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.planning.preview_routes',
      httpMethod: 'POST',
      body: <String, String>{
        'plan_name': planName,
        if (instructions.isNotEmpty) 'nl_instructions': instructions,
      },
    );
    return _message(payload);
  }

  Future<Map<String, dynamic>> applyPlanRoutes({
    required String planName,
    required List<dynamic> clusters,
    bool enhance = false,
  }) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.planning.apply_routes',
      httpMethod: 'POST',
      body: <String, String>{
        'plan_name': planName,
        'clusters_json': jsonEncode(clusters),
        'enhance': enhance ? '1' : '0',
      },
    );
    return _message(payload);
  }

  Future<Map<String, dynamic>> createPlanPickLists(String planName) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.planning.create_pick_lists',
      httpMethod: 'POST',
      body: <String, String>{'plan_name': planName},
    );
    return _message(payload);
  }

  Future<List<PickListSummary>> getPickQueue(String queue) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.picking.get_queue',
      query: <String, String>{'queue': queue},
    );
    final rows =
        (_message(payload)['pick_lists'] as List?) ?? const <dynamic>[];
    return rows
        .map(
          (dynamic row) =>
              PickListSummary.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  Future<PickListDetail> getPickList(String name) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.picking.get_pick_list',
      query: <String, String>{'pick_list_name': name},
    );
    return PickListDetail.fromJson(
      Map<String, dynamic>.from(_message(payload)['pick_list'] as Map),
    );
  }

  Future<void> claimPickList(String name) async {
    await _call(
      'neuradix_cassar_ops.api.v1.picking.claim_pick_list',
      httpMethod: 'POST',
      body: <String, String>{'pick_list_name': name},
    );
  }

  Future<void> recordScan({
    required String eventId,
    required String pickList,
    required String code,
    double qty = 1,
    String deviceId = '',
    String? clientTimestamp,
  }) async {
    await _call(
      'neuradix_cassar_ops.api.v1.picking.record_scan',
      httpMethod: 'POST',
      body: <String, String>{
        'event_id': eventId,
        'pick_list_name': pickList,
        'scanned_code': code,
        'qty': '$qty',
        'device_id': deviceId,
        if (clientTimestamp != null) 'client_timestamp': clientTimestamp,
      },
    );
  }

  Future<Map<String, dynamic>> pushEventBatch(
    List<PendingOpsEvent> events,
  ) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.sync.push_event_batch',
      httpMethod: 'POST',
      body: <String, String>{
        'events_json': jsonEncode(
          events
              .map((PendingOpsEvent event) => event.toApiPayload())
              .toList(growable: false),
        ),
      },
    );
    return _message(payload);
  }

  Future<Map<String, dynamic>> finalizePickList({
    required String eventId,
    required String name,
    String deviceId = '',
    String? clientTimestamp,
  }) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.picking.finalize_pick_list',
      httpMethod: 'POST',
      body: <String, String>{
        'event_id': eventId,
        'pick_list_name': name,
        'device_id': deviceId,
        if (clientTimestamp != null) 'client_timestamp': clientTimestamp,
      },
    );
    return _message(payload);
  }

  Future<Map<String, dynamic>> reviewPickList({
    required String action,
    required String eventId,
    required String name,
    String notes = '',
    String deviceId = '',
    String? clientTimestamp,
  }) async {
    if (!const <String>{'claim', 'approve', 'reject'}.contains(action)) {
      throw const OpsApiException('Unsupported checking action.');
    }
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.checking.$action',
      httpMethod: 'POST',
      body: <String, String>{
        'event_id': eventId,
        'pick_list_name': name,
        if (notes.isNotEmpty) 'notes': notes,
        'device_id': deviceId,
        if (clientTimestamp != null) 'client_timestamp': clientTimestamp,
      },
    );
    return _message(payload);
  }

  Future<List<RouteSummary>> getRoutes() async {
    final payload = await _call('neuradix_cassar_ops.api.v1.routes.get_routes');
    final rows = (_message(payload)['routes'] as List?) ?? const <dynamic>[];
    return rows
        .map(
          (dynamic row) =>
              RouteSummary.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false);
  }

  Future<RouteDetail> getRoute(String name) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.routes.get_route',
      query: <String, String>{'route_name': name},
    );
    return RouteDetail.fromJson(
      Map<String, dynamic>.from(_message(payload)['route'] as Map),
    );
  }

  Future<RouteLoadManifest> getLoadManifest(String routeName) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.loading.get_manifest',
      query: <String, String>{'route_name': routeName},
    );
    return RouteLoadManifest.fromJson(
      Map<String, dynamic>.from(_message(payload)['route'] as Map),
    );
  }

  Future<Map<String, dynamic>> prepareLoadManifest(String routeName) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.loading.prepare_manifest',
      httpMethod: 'POST',
      body: <String, String>{'route_name': routeName},
    );
    return _message(payload);
  }

  Future<Map<String, dynamic>> runLoadAction({
    required String action,
    required String eventId,
    required String routeName,
    String deviceId = '',
    String? clientTimestamp,
  }) async {
    if (!const <String>{'start', 'complete', 'dispatch'}.contains(action)) {
      throw const OpsApiException('Unsupported loading action.');
    }
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.loading.$action',
      httpMethod: 'POST',
      body: <String, String>{
        'event_id': eventId,
        'route_name': routeName,
        'device_id': deviceId,
        if (clientTimestamp != null) 'client_timestamp': clientTimestamp,
      },
    );
    return _message(payload);
  }

  Future<Map<String, dynamic>> recordLoadScan({
    required String eventId,
    required String routeName,
    required String code,
    double qty = 1,
    String deviceId = '',
    String? clientTimestamp,
  }) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.loading.scan',
      httpMethod: 'POST',
      body: <String, String>{
        'event_id': eventId,
        'route_name': routeName,
        'scanned_code': code,
        'qty': '$qty',
        'device_id': deviceId,
        if (clientTimestamp != null) 'client_timestamp': clientTimestamp,
      },
    );
    return _message(payload);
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
    String deviceId = '',
    String? clientTimestamp,
  }) async {
    final payload = await _call(
      'neuradix_cassar_ops.api.v1.routes.submit_proof_of_delivery',
      httpMethod: 'POST',
      jsonBody: <String, dynamic>{
        'event_id': eventId,
        'route_name': routeName,
        'stop_name': stopName,
        'recipient_name': recipientName,
        'signature_base64': signatureBase64,
        'delivery_result': deliveryResult,
        'delivered_quantities_json': jsonEncode(deliveredQuantities),
        'failure_reason': failureReason,
        'photo_base64': photoBase64,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        'collection_amount': collectionAmount,
        'collection_mode': collectionMode,
        'collection_reference': collectionReference,
        'notes': notes,
        'device_id': deviceId,
        if (clientTimestamp != null) 'client_timestamp': clientTimestamp,
      },
    );
    return _message(payload);
  }

  Future<Map<String, dynamic>> _call(
    String endpoint, {
    String httpMethod = 'GET',
    bool authenticated = true,
    Map<String, String> query = const <String, String>{},
    Map<String, String>? body,
    Map<String, dynamic>? jsonBody,
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/api/method/$endpoint',
    ).replace(queryParameters: query.isEmpty ? null : query);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (jsonBody != null) 'Content-Type': 'application/json',
      if (authenticated) 'Authorization': 'token $_apiKey:$_apiSecret',
    };
    final http.Response response;
    try {
      response = await (httpMethod == 'POST'
              ? _client.post(
                uri,
                headers: headers,
                body: jsonBody == null ? body : jsonEncode(jsonBody),
              )
              : _client.get(uri, headers: headers))
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw OpsApiException(
        'The backend did not respond. Check the backend URL and network connection.',
        retryable: true,
      );
    } on http.ClientException catch (exception) {
      throw OpsApiException(
        'Cannot reach $_baseUrl. Check the backend URL and network connection. '
        '(${exception.message})',
        retryable: true,
      );
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw OpsApiException(_errorMessage(decoded, response.statusCode));
    }
    return decoded;
  }

  static Map<String, dynamic> _message(Map<String, dynamic> payload) =>
      Map<String, dynamic>.from((payload['message'] as Map?) ?? payload);

  static String _errorMessage(Map<String, dynamic> payload, int status) {
    final serverMessages = payload['_server_messages'];
    if (serverMessages is String && serverMessages.isNotEmpty) {
      try {
        final outer = jsonDecode(serverMessages) as List<dynamic>;
        final inner = jsonDecode('${outer.first}') as Map<String, dynamic>;
        return '${inner['message'] ?? 'Backend request failed ($status).'}';
      } catch (_) {
        // Fall through to the generic Frappe exception payload.
      }
    }
    return '${payload['exception'] ?? payload['message'] ?? 'Backend request failed ($status).'}';
  }

  static String _normalize(String value) =>
      value.trim().replaceAll(RegExp(r'/+$'), '');
}
