import 'package:flutter_test/flutter_test.dart';
import 'package:neuradix_cassar_ops/src/domain/models.dart';

void main() {
  test('bootstrap parses role features and Insight capabilities', () {
    final bootstrap = OpsBootstrap.fromJson(<String, dynamic>{
      'user': 'picker@example.com',
      'roles': <String>['Cassar Picker'],
      'features': <String, dynamic>{
        'planning': false,
        'picking': true,
        'offline_events': true,
      },
      'insight': <String, dynamic>{
        'transport_planning': true,
        'picking_hub': true,
      },
      'delivery_requirements': <String, dynamic>{
        'require_signature': true,
        'require_gps': true,
        'enable_driver_collections': false,
      },
      'defaults': <String, dynamic>{
        'company': 'Cassar Ltd',
        'source_warehouse': 'Stores - CC',
        'collection_mode': 'Cash',
      },
    });

    expect(bootstrap.user, 'picker@example.com');
    expect(bootstrap.features.picking, isTrue);
    expect(bootstrap.features.planning, isFalse);
    expect(bootstrap.insightCapabilities['transport_planning'], isTrue);
    expect(bootstrap.deliveryRequirements.requireGps, isTrue);
    expect(bootstrap.deliveryRequirements.enableDriverCollections, isFalse);
    expect(bootstrap.defaults.company, 'Cassar Ltd');
    expect(bootstrap.defaults.sourceWarehouse, 'Stores - CC');
    expect(bootstrap.defaults.collectionMode, 'Cash');
  });

  test('pick progress is clamped and numeric strings are parsed', () {
    final row = PickListSummary.fromJson(<String, dynamic>{
      'name': 'PICK-001',
      'line_count': '2',
      'total_qty': '5',
      'picked_qty': '7',
    });

    expect(row.lineCount, 2);
    expect(row.progress, 1);
  });

  test('route detail parses stops and linked sales orders', () {
    final route = RouteDetail.fromJson(<String, dynamic>{
      'name': 'ROUTE-001',
      'transport_plan': 'PLAN-001',
      'delivery_date': '2026-08-27',
      'status': 'Dispatched',
      'stops': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'STOP-001',
          'sequence': '1',
          'customer': 'CUSTOMER-001',
          'customer_name': 'Harbour Market',
          'status': 'Queued',
          'planned_amount_due': '74.50',
          'documents': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'ROW-001',
              'ref_type': 'Sales Order',
              'ref_name': 'SO-001',
              'amount_due': '74.50',
              'delivery_status': 'Undelivered',
              'payment_status': 'Unpaid',
            },
          ],
        },
      ],
    });

    expect(route.stops.single.customerName, 'Harbour Market');
    expect(route.stops.single.amountDue, 74.5);
    expect(route.stops.single.documents.single.referenceName, 'SO-001');
    expect(route.stops.single.isDelivered, isFalse);
  });

  test('route manifest parses loading progress and barcodes', () {
    final manifest = RouteLoadManifest.fromJson(<String, dynamic>{
      'name': 'ROUTE-001',
      'status': 'Loading',
      'vehicle': 'VAN-01',
      'driver': 'DRIVER-01',
      'vehicle_transit_warehouse': 'VAN-01 - TRANSIT',
      'load_lines': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'LINE-001',
          'item_code': 'ITEM-001',
          'item_name': 'Sparkling Water',
          'sales_order': 'SO-001',
          'stop': 'STOP-001',
          'warehouse': 'Stores - CC',
          'uom': 'Case',
          'qty': '4',
          'loaded_qty': '3',
          'status': 'Partially Picked',
          'barcodes': <String>['5902608260013'],
        },
      ],
    });

    expect(manifest.totalQty, 4);
    expect(manifest.loadedQty, 3);
    expect(manifest.complete, isFalse);
    expect(manifest.lines.single.barcodes.single, '5902608260013');
  });
}
