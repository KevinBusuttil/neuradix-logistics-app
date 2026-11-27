class OpsSession {
  const OpsSession({
    required this.baseUrl,
    required this.username,
    required this.apiKey,
    required this.apiSecret,
  });

  final String baseUrl;
  final String username;
  final String apiKey;
  final String apiSecret;

  Map<String, String> toMap() => <String, String>{
    'base_url': baseUrl,
    'username': username,
    'api_key': apiKey,
    'api_secret': apiSecret,
  };

  factory OpsSession.fromMap(Map<String, String> map) => OpsSession(
    baseUrl: map['base_url'] ?? '',
    username: map['username'] ?? '',
    apiKey: map['api_key'] ?? '',
    apiSecret: map['api_secret'] ?? '',
  );
}

class PendingOpsEvent {
  const PendingOpsEvent({
    required this.eventId,
    required this.eventType,
    required this.aggregateId,
    required this.payload,
    required this.createdAt,
  });

  final String eventId;
  final String eventType;
  final String aggregateId;
  final Map<String, dynamic> payload;
  final String createdAt;

  Map<String, dynamic> toApiPayload() => <String, dynamic>{
    'event_id': eventId,
    'event_type': eventType,
    'client_timestamp': createdAt,
    ...payload,
  };
}

class OpsFeatures {
  const OpsFeatures({
    this.planning = false,
    this.picking = false,
    this.checking = false,
    this.loading = false,
    this.delivery = false,
    this.offlineEvents = true,
  });

  final bool planning;
  final bool picking;
  final bool checking;
  final bool loading;
  final bool delivery;
  final bool offlineEvents;

  factory OpsFeatures.fromJson(Map<String, dynamic> json) => OpsFeatures(
    planning: json['planning'] == true,
    picking: json['picking'] == true,
    checking: json['checking'] == true,
    loading: json['loading'] == true,
    delivery: json['delivery'] == true,
    offlineEvents: json['offline_events'] != false,
  );
}

class OperationsDefaults {
  const OperationsDefaults({
    this.company = '',
    this.sourceWarehouse = '',
    this.collectionMode = '',
  });

  final String company;
  final String sourceWarehouse;
  final String collectionMode;

  factory OperationsDefaults.fromJson(Map<String, dynamic> json) =>
      OperationsDefaults(
        company: '${json['company'] ?? ''}',
        sourceWarehouse: '${json['source_warehouse'] ?? ''}',
        collectionMode: '${json['collection_mode'] ?? ''}',
      );
}

class OpsBootstrap {
  const OpsBootstrap({
    required this.user,
    required this.roles,
    required this.features,
    required this.insightCapabilities,
    this.deliveryRequirements = const DeliveryRequirements(),
    this.defaults = const OperationsDefaults(),
  });

  final String user;
  final List<String> roles;
  final OpsFeatures features;
  final Map<String, bool> insightCapabilities;
  final DeliveryRequirements deliveryRequirements;
  final OperationsDefaults defaults;

  factory OpsBootstrap.fromJson(Map<String, dynamic> json) {
    final insight = Map<String, dynamic>.from(
      (json['insight'] as Map?) ?? const <String, dynamic>{},
    );
    return OpsBootstrap(
      user: '${json['user'] ?? ''}',
      roles: ((json['roles'] as List?) ?? const <dynamic>[])
          .map((dynamic role) => '$role')
          .toList(growable: false),
      features: OpsFeatures.fromJson(
        Map<String, dynamic>.from(
          (json['features'] as Map?) ?? const <String, dynamic>{},
        ),
      ),
      insightCapabilities: insight.map(
        (String key, dynamic value) =>
            MapEntry<String, bool>(key, value == true),
      ),
      deliveryRequirements: DeliveryRequirements.fromJson(
        Map<String, dynamic>.from(
          (json['delivery_requirements'] as Map?) ?? const <String, dynamic>{},
        ),
      ),
      defaults: OperationsDefaults.fromJson(
        Map<String, dynamic>.from(
          (json['defaults'] as Map?) ?? const <String, dynamic>{},
        ),
      ),
    );
  }
}

class DeliveryRequirements {
  const DeliveryRequirements({
    this.requireSignature = true,
    this.requireGps = false,
    this.enableDriverCollections = true,
  });

  final bool requireSignature;
  final bool requireGps;
  final bool enableDriverCollections;

  factory DeliveryRequirements.fromJson(Map<String, dynamic> json) =>
      DeliveryRequirements(
        requireSignature: json['require_signature'] != false,
        requireGps: json['require_gps'] == true,
        enableDriverCollections: json['enable_driver_collections'] != false,
      );
}

class PickListSummary {
  const PickListSummary({
    required this.name,
    required this.customer,
    required this.route,
    required this.status,
    required this.picker,
    required this.lineCount,
    required this.totalQty,
    required this.pickedQty,
    this.checkingStatus = '',
    this.checker = '',
    this.docstatus = 0,
  });

  final String name;
  final String customer;
  final String route;
  final String status;
  final String picker;
  final int lineCount;
  final double totalQty;
  final double pickedQty;
  final String checkingStatus;
  final String checker;
  final int docstatus;

  double get progress => totalQty <= 0 ? 0 : (pickedQty / totalQty).clamp(0, 1);

  factory PickListSummary.fromJson(Map<String, dynamic> json) =>
      PickListSummary(
        name: '${json['name'] ?? ''}',
        customer: '${json['customer'] ?? ''}',
        route: '${json['transport_route'] ?? ''}',
        status: '${json['picking_status'] ?? 'Not Claimed'}',
        picker: '${json['picker'] ?? ''}',
        lineCount: _asInt(json['line_count']),
        totalQty: _asDouble(json['total_qty']),
        pickedQty: _asDouble(json['picked_qty']),
        checkingStatus: '${json['checking_status'] ?? ''}',
        checker: '${json['checker'] ?? ''}',
        docstatus: _asInt(json['docstatus']),
      );
}

class PickLine {
  const PickLine({
    required this.name,
    required this.itemCode,
    required this.itemName,
    required this.warehouse,
    required this.uom,
    required this.qty,
    required this.pickedQty,
    required this.barcodes,
  });

  final String name;
  final String itemCode;
  final String itemName;
  final String warehouse;
  final String uom;
  final double qty;
  final double pickedQty;
  final List<String> barcodes;

  factory PickLine.fromJson(Map<String, dynamic> json) => PickLine(
    name: '${json['name'] ?? ''}',
    itemCode: '${json['item_code'] ?? ''}',
    itemName: '${json['item_name'] ?? ''}',
    warehouse: '${json['warehouse'] ?? ''}',
    uom: '${json['uom'] ?? ''}',
    qty: _asDouble(json['qty']),
    pickedQty: _asDouble(json['picked_qty']),
    barcodes: ((json['barcodes'] as List?) ?? const <dynamic>[])
        .map((dynamic value) => '$value')
        .toList(growable: false),
  );
}

class PickListDetail {
  const PickListDetail({
    required this.name,
    required this.customer,
    required this.status,
    required this.picker,
    required this.lines,
    this.checkingStatus = '',
    this.checker = '',
    this.checkNotes = '',
    this.docstatus = 0,
  });

  final String name;
  final String customer;
  final String status;
  final String picker;
  final List<PickLine> lines;
  final String checkingStatus;
  final String checker;
  final String checkNotes;
  final int docstatus;

  factory PickListDetail.fromJson(Map<String, dynamic> json) => PickListDetail(
    name: '${json['name'] ?? ''}',
    customer: '${json['customer'] ?? ''}',
    status: '${json['picking_status'] ?? ''}',
    picker: '${json['picker'] ?? ''}',
    checkingStatus: '${json['checking_status'] ?? ''}',
    checker: '${json['checker'] ?? ''}',
    checkNotes: '${json['check_notes'] ?? ''}',
    docstatus: _asInt(json['docstatus']),
    lines: ((json['lines'] as List?) ?? const <dynamic>[])
        .map(
          (dynamic row) =>
              PickLine.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false),
  );
}

class TransportPlanSummary {
  const TransportPlanSummary({
    required this.name,
    required this.planDate,
    required this.status,
    required this.company,
    required this.warehouse,
    required this.routeCount,
    required this.stopCount,
  });

  final String name;
  final String planDate;
  final String status;
  final String company;
  final String warehouse;
  final int routeCount;
  final int stopCount;

  factory TransportPlanSummary.fromJson(Map<String, dynamic> json) =>
      TransportPlanSummary(
        name: '${json['name'] ?? ''}',
        planDate: '${json['plan_date'] ?? ''}',
        status: '${json['status'] ?? ''}',
        company: '${json['company'] ?? ''}',
        warehouse: '${json['source_warehouse'] ?? ''}',
        routeCount: _asInt(json['total_routes']),
        stopCount: _asInt(json['total_stops']),
      );
}

class RouteSummary {
  const RouteSummary({
    required this.name,
    required this.plan,
    required this.deliveryDate,
    required this.status,
    required this.vehicle,
    required this.driver,
    required this.stopCount,
    required this.deliveredStops,
  });

  final String name;
  final String plan;
  final String deliveryDate;
  final String status;
  final String vehicle;
  final String driver;
  final int stopCount;
  final int deliveredStops;

  factory RouteSummary.fromJson(Map<String, dynamic> json) => RouteSummary(
    name: '${json['name'] ?? ''}',
    plan: '${json['transport_plan'] ?? ''}',
    deliveryDate: '${json['delivery_date'] ?? ''}',
    status: '${json['status'] ?? ''}',
    vehicle: '${json['vehicle'] ?? ''}',
    driver: '${json['driver'] ?? ''}',
    stopCount: _asInt(json['stop_count']),
    deliveredStops: _asInt(json['delivered_stops']),
  );
}

class RouteDocument {
  const RouteDocument({
    required this.name,
    required this.referenceType,
    required this.referenceName,
    required this.deliveryStatus,
    required this.paymentStatus,
    required this.amountDue,
    required this.outstandingAmount,
    this.items = const <RouteOrderItem>[],
  });

  final String name;
  final String referenceType;
  final String referenceName;
  final String deliveryStatus;
  final String paymentStatus;
  final double amountDue;
  final double outstandingAmount;
  final List<RouteOrderItem> items;

  factory RouteDocument.fromJson(Map<String, dynamic> json) => RouteDocument(
    name: '${json['name'] ?? ''}',
    referenceType: '${json['ref_type'] ?? ''}',
    referenceName: '${json['ref_name'] ?? ''}',
    deliveryStatus: '${json['delivery_status'] ?? ''}',
    paymentStatus: '${json['payment_status'] ?? ''}',
    amountDue: _asDouble(json['amount_due']),
    outstandingAmount: _asDouble(json['outstanding_amount']),
    items: ((json['items'] as List?) ?? const <dynamic>[])
        .map(
          (dynamic row) =>
              RouteOrderItem.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false),
  );
}

class RouteOrderItem {
  const RouteOrderItem({
    required this.salesOrder,
    required this.itemCode,
    required this.itemName,
    required this.qty,
    required this.uom,
  });

  final String salesOrder;
  final String itemCode;
  final String itemName;
  final double qty;
  final String uom;

  factory RouteOrderItem.fromJson(Map<String, dynamic> json) => RouteOrderItem(
    salesOrder: '${json['sales_order'] ?? ''}',
    itemCode: '${json['item_code'] ?? ''}',
    itemName: '${json['item_name'] ?? ''}',
    qty: _asDouble(json['qty']),
    uom: '${json['uom'] ?? json['stock_uom'] ?? ''}',
  );
}

class RouteStop {
  const RouteStop({
    required this.name,
    required this.sequence,
    required this.customer,
    required this.customerName,
    required this.phone,
    required this.status,
    required this.instructions,
    required this.deliveredNotes,
    required this.amountDue,
    required this.documents,
  });

  final String name;
  final int sequence;
  final String customer;
  final String customerName;
  final String phone;
  final String status;
  final String instructions;
  final String deliveredNotes;
  final double amountDue;
  final List<RouteDocument> documents;

  bool get isDelivered => status == 'Delivered';
  bool get isTerminal => const <String>{
    'Delivered',
    'Partially Delivered',
    'Failed',
  }.contains(status);

  factory RouteStop.fromJson(Map<String, dynamic> json) => RouteStop(
    name: '${json['name'] ?? ''}',
    sequence: _asInt(json['sequence']),
    customer: '${json['customer'] ?? ''}',
    customerName: '${json['customer_name'] ?? json['customer'] ?? ''}',
    phone: '${json['phone'] ?? ''}',
    status: '${json['status'] ?? ''}',
    instructions: '${json['special_instructions'] ?? ''}',
    deliveredNotes: '${json['delivered_notes'] ?? ''}',
    amountDue: _asDouble(json['planned_amount_due']),
    documents: ((json['documents'] as List?) ?? const <dynamic>[])
        .map(
          (dynamic row) =>
              RouteDocument.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false),
  );
}

class RouteDetail {
  const RouteDetail({
    required this.name,
    required this.plan,
    required this.deliveryDate,
    required this.status,
    required this.vehicle,
    required this.driver,
    required this.stops,
    this.transitWarehouse = '',
  });

  final String name;
  final String plan;
  final String deliveryDate;
  final String status;
  final String vehicle;
  final String driver;
  final List<RouteStop> stops;
  final String transitWarehouse;

  factory RouteDetail.fromJson(Map<String, dynamic> json) => RouteDetail(
    name: '${json['name'] ?? ''}',
    plan: '${json['transport_plan'] ?? ''}',
    deliveryDate: '${json['delivery_date'] ?? ''}',
    status: '${json['status'] ?? ''}',
    vehicle: '${json['vehicle'] ?? ''}',
    driver: '${json['driver'] ?? ''}',
    transitWarehouse: '${json['vehicle_transit_warehouse'] ?? ''}',
    stops: ((json['stops'] as List?) ?? const <dynamic>[])
        .map(
          (dynamic row) =>
              RouteStop.fromJson(Map<String, dynamic>.from(row as Map)),
        )
        .toList(growable: false),
  );
}

class LoadManifestLine {
  const LoadManifestLine({
    required this.name,
    required this.itemCode,
    required this.itemName,
    required this.salesOrder,
    required this.stop,
    required this.warehouse,
    required this.uom,
    required this.qty,
    required this.loadedQty,
    required this.status,
    required this.barcodes,
  });

  final String name;
  final String itemCode;
  final String itemName;
  final String salesOrder;
  final String stop;
  final String warehouse;
  final String uom;
  final double qty;
  final double loadedQty;
  final String status;
  final List<String> barcodes;

  bool get complete => loadedQty >= qty;

  factory LoadManifestLine.fromJson(Map<String, dynamic> json) =>
      LoadManifestLine(
        name: '${json['name'] ?? ''}',
        itemCode: '${json['item_code'] ?? ''}',
        itemName: '${json['item_name'] ?? ''}',
        salesOrder: '${json['sales_order'] ?? ''}',
        stop: '${json['stop'] ?? ''}',
        warehouse: '${json['warehouse'] ?? ''}',
        uom: '${json['uom'] ?? json['stock_uom'] ?? ''}',
        qty: _asDouble(json['qty']),
        loadedQty: _asDouble(json['loaded_qty']),
        status: '${json['status'] ?? 'Pending'}',
        barcodes: ((json['barcodes'] as List?) ?? const <dynamic>[])
            .map((dynamic value) => '$value')
            .toList(growable: false),
      );
}

class RouteLoadManifest {
  const RouteLoadManifest({
    required this.routeName,
    required this.status,
    required this.vehicle,
    required this.driver,
    required this.transitWarehouse,
    required this.lines,
  });

  final String routeName;
  final String status;
  final String vehicle;
  final String driver;
  final String transitWarehouse;
  final List<LoadManifestLine> lines;

  double get totalQty => lines.fold(0, (double sum, row) => sum + row.qty);
  double get loadedQty =>
      lines.fold(0, (double sum, row) => sum + row.loadedQty);
  bool get complete => lines.isNotEmpty && lines.every((row) => row.complete);

  factory RouteLoadManifest.fromJson(Map<String, dynamic> json) =>
      RouteLoadManifest(
        routeName: '${json['name'] ?? ''}',
        status: '${json['status'] ?? ''}',
        vehicle: '${json['vehicle'] ?? ''}',
        driver: '${json['driver'] ?? ''}',
        transitWarehouse: '${json['vehicle_transit_warehouse'] ?? ''}',
        lines: ((json['load_lines'] as List?) ?? const <dynamic>[])
            .map(
              (dynamic row) => LoadManifestLine.fromJson(
                Map<String, dynamic>.from(row as Map),
              ),
            )
            .toList(growable: false),
      );
}

double _asDouble(dynamic value) => double.tryParse('$value') ?? 0;
int _asInt(dynamic value) => int.tryParse('$value') ?? 0;
