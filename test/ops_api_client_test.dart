import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:neuradix_cassar_ops/src/data/ops_api_client.dart';

void main() {
  test('login reports a bounded connection timeout', () async {
    final client = MockClient((_) => Completer<http.Response>().future);
    final api = OpsApiClient(
      baseUrl: 'http://10.0.2.2:8008',
      client: client,
      requestTimeout: const Duration(milliseconds: 1),
    );

    await expectLater(
      api.login(username: 'picker@example.com', password: 'secret'),
      throwsA(
        isA<OpsApiException>()
            .having(
              (exception) => exception.message,
              'message',
              contains('backend did not respond'),
            )
            .having((exception) => exception.retryable, 'retryable', isTrue),
      ),
    );
  });

  test('login reports an unreachable backend clearly', () async {
    final client = MockClient(
      (_) async => throw http.ClientException('refused'),
    );
    final api = OpsApiClient(baseUrl: 'http://10.0.2.2:8008', client: client);

    await expectLater(
      api.login(username: 'picker@example.com', password: 'secret'),
      throwsA(
        isA<OpsApiException>().having(
          (exception) => exception.message,
          'message',
          contains('Cannot reach http://10.0.2.2:8008'),
        ),
      ),
    );
  });

  test('proof of delivery sends signature metadata as JSON', () async {
    late http.Request recorded;
    final client = MockClient((http.Request request) async {
      recorded = request;
      return http.Response(
        jsonEncode(<String, dynamic>{
          'message': <String, dynamic>{
            'status': 'accepted',
            'result': <String, dynamic>{'stop_status': 'Delivered'},
          },
        }),
        200,
      );
    });
    final api = OpsApiClient(baseUrl: 'http://10.0.2.2:8008', client: client);

    final response = await api.submitProofOfDelivery(
      eventId: 'pod-001',
      routeName: 'ROUTE-001',
      stopName: 'STOP-001',
      recipientName: 'Alex Customer',
      signatureBase64: 'data:image/png;base64,AAAA',
      notes: 'Received',
    );

    final body = jsonDecode(recorded.body) as Map<String, dynamic>;
    expect(recorded.method, 'POST');
    expect(recorded.headers['content-type'], contains('application/json'));
    expect(body['recipient_name'], 'Alex Customer');
    expect(body['signature_base64'], startsWith('data:image/png;base64,'));
    expect(body['delivery_result'], 'Delivered');
    expect(response['status'], 'accepted');
  });

  test('loading scan sends a stable event contract', () async {
    late http.Request recorded;
    final api = OpsApiClient(
      baseUrl: 'http://10.0.2.2:8008',
      client: MockClient((http.Request request) async {
        recorded = request;
        return http.Response(
          jsonEncode(<String, dynamic>{'message': <String, dynamic>{}}),
          200,
        );
      }),
    );

    await api.recordLoadScan(
      eventId: 'load-001',
      routeName: 'ROUTE-001',
      code: '5902608260013',
      qty: 3,
      deviceId: 'tablet-01',
      clientTimestamp: '2026-09-03T12:00:00Z',
    );

    expect(
      recorded.url.path,
      contains('neuradix_cassar_ops.api.v1.loading.scan'),
    );
    expect(recorded.bodyFields['event_id'], 'load-001');
    expect(recorded.bodyFields['route_name'], 'ROUTE-001');
    expect(recorded.bodyFields['scanned_code'], '5902608260013');
    expect(recorded.bodyFields['qty'], '3.0');
  });

  test(
    'proof of delivery serializes partial quantities and evidence',
    () async {
      late http.Request recorded;
      final api = OpsApiClient(
        baseUrl: 'http://10.0.2.2:8008',
        client: MockClient((http.Request request) async {
          recorded = request;
          return http.Response(
            jsonEncode(<String, dynamic>{'message': <String, dynamic>{}}),
            200,
          );
        }),
      );

      await api.submitProofOfDelivery(
        eventId: 'pod-partial-001',
        routeName: 'ROUTE-001',
        stopName: 'STOP-001',
        recipientName: 'Alex Customer',
        signatureBase64: 'data:image/png;base64,AAAA',
        deliveryResult: 'Partially Delivered',
        deliveredQuantities: <Map<String, dynamic>>[
          <String, dynamic>{
            'sales_order': 'SO-001',
            'item_code': 'ITEM-001',
            'qty': 2,
          },
        ],
        photoBase64: 'data:image/jpeg;base64,BBBB',
        latitude: 35.8997,
        longitude: 14.5147,
        collectionAmount: 20,
        collectionMode: 'Cash',
      );

      final body = jsonDecode(recorded.body) as Map<String, dynamic>;
      final quantities =
          jsonDecode('${body['delivered_quantities_json']}') as List<dynamic>;
      expect(body['delivery_result'], 'Partially Delivered');
      expect(quantities.single['item_code'], 'ITEM-001');
      expect(body['latitude'], 35.8997);
      expect(body['collection_amount'], 20.0);
    },
  );

  test('backend validation failures are not retryable', () async {
    final api = OpsApiClient(
      baseUrl: 'http://10.0.2.2:8008',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode(<String, dynamic>{'message': 'Pick List is incomplete.'}),
          417,
        ),
      ),
    );

    await expectLater(
      api.finalizePickList(eventId: 'finalize-001', name: 'PICK-001'),
      throwsA(
        isA<OpsApiException>()
            .having((exception) => exception.retryable, 'retryable', isFalse)
            .having(
              (exception) => exception.message,
              'message',
              contains('incomplete'),
            ),
      ),
    );
  });

  test('planner workflow previews, confirms, and creates Pick Lists', () async {
    final requests = <http.Request>[];
    final api = OpsApiClient(
      baseUrl: 'http://10.0.2.2:8008',
      client: MockClient((http.Request request) async {
        requests.add(request);
        if (request.url.path.endsWith('preview_routes')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'message': <String, dynamic>{
                'clusters': <Map<String, dynamic>>[
                  <String, dynamic>{'cluster_idx': 0, 'stop_count': 2},
                ],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'message': <String, dynamic>{'created_count': 2},
          }),
          200,
        );
      }),
    );

    final preview = await api.previewPlanRoutes(
      planName: 'PLAN-001',
      instructions: 'Keep Gozo together',
    );
    await api.applyPlanRoutes(
      planName: 'PLAN-001',
      clusters: preview['clusters'] as List<dynamic>,
      enhance: true,
    );
    await api.createPlanPickLists('PLAN-001');

    expect(requests, hasLength(3));
    expect(requests[0].url.path, endsWith('planning.preview_routes'));
    expect(requests[0].bodyFields['nl_instructions'], 'Keep Gozo together');
    expect(requests[1].url.path, endsWith('planning.apply_routes'));
    expect(requests[1].bodyFields['enhance'], '1');
    expect(
      jsonDecode(requests[1].bodyFields['clusters_json']!) as List<dynamic>,
      hasLength(1),
    );
    expect(requests[2].url.path, endsWith('planning.create_pick_lists'));
  });
}
