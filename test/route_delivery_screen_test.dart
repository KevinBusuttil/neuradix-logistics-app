import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neuradix_cassar_ops/src/app/ops_theme.dart';
import 'package:neuradix_cassar_ops/src/domain/models.dart';
import 'package:neuradix_cassar_ops/src/ui/route_delivery_screen.dart';

void main() {
  test('signature controller requires a meaningful stroke', () {
    final controller = SignatureController();
    controller.start(const Offset(1, 1));
    controller.append(const Offset(2, 2));
    expect(controller.hasSignature, isFalse);
    controller.append(const Offset(3, 3));
    expect(controller.hasSignature, isTrue);
    controller.clear();
    expect(controller.hasSignature, isFalse);
  });

  testWidgets('delivery screen captures recipient and a PNG signature', (
    WidgetTester tester,
  ) async {
    ProofOfDeliverySubmission? submission;
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: SignatureCaptureScreen(
          route: _route(),
          stop: _route().stops.single,
          eventId: 'pod-event-001',
          signatureEncoder:
              (_) async => Uint8List.fromList(<int>[
                0x89,
                0x50,
                0x4e,
                0x47,
                0x0d,
                0x0a,
                0x1a,
                0x0a,
              ]),
          onSubmit: (ProofOfDeliverySubmission value) async {
            submission = value;
            return <String, dynamic>{'status': 'accepted'};
          },
        ),
      ),
    );

    expect(find.text('Proof of delivery'), findsOneWidget);
    expect(find.text('Harbour Market'), findsOneWidget);
    expect(find.byKey(const Key('pod-signature-pad')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('pod-recipient-name')),
      'Alex Customer',
    );
    final pad = find.byKey(const Key('pod-signature-pad'));
    final gesture = await tester.startGesture(tester.getCenter(pad));
    await gesture.moveBy(const Offset(60, 20));
    await gesture.moveBy(const Offset(60, -30));
    await gesture.moveBy(const Offset(40, 35));
    await gesture.up();
    await tester.pump();
    expect(tester.widget<SignaturePad>(pad).controller.hasSignature, isTrue);
    final confirm = find.byKey(const Key('confirm-delivery'));
    await tester.ensureVisible(confirm);
    await tester.pump();
    await tester.tap(confirm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(submission?.recipientName, 'Alex Customer');
    expect(submission?.signatureBase64, startsWith('data:image/png;base64,'));
    expect(submission?.eventId, 'pod-event-001');
  });

  testWidgets('signature pad owns vertical strokes instead of scrolling', (
    WidgetTester tester,
  ) async {
    final controller = SignatureController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: <Widget>[
              const SizedBox(height: 300),
              SizedBox(
                height: 300,
                child: SignaturePad(controller: controller),
              ),
              const SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );

    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    final startingOffset = scrollable.position.pixels;
    final pad = find.byType(SignaturePad);
    final gesture = await tester.startGesture(tester.getCenter(pad));
    await gesture.moveBy(const Offset(0, -60));
    await gesture.moveBy(const Offset(0, -60));
    await gesture.moveBy(const Offset(0, -60));
    await gesture.up();
    await tester.pump();

    expect(controller.hasSignature, isTrue);
    expect(scrollable.position.pixels, startingOffset);
  });

  testWidgets('partial delivery captures delivered quantities', (
    WidgetTester tester,
  ) async {
    ProofOfDeliverySubmission? submission;
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: SignatureCaptureScreen(
          route: _route(),
          stop: _route().stops.single,
          eventId: 'pod-partial-001',
          signatureEncoder:
              (_) async => Uint8List.fromList(<int>[0x89, 0x50, 0x4e, 0x47]),
          onSubmit: (value) async {
            submission = value;
            return <String, dynamic>{'status': 'accepted'};
          },
        ),
      ),
    );

    await tester.tap(find.text('Partially Delivered'));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('pod-recipient-name')),
      'Alex Customer',
    );
    await tester.enterText(
      find.byKey(const Key('delivered-qty-SO-001-ITEM-001')),
      '1',
    );
    final pad = find.byKey(const Key('pod-signature-pad'));
    await tester.ensureVisible(pad);
    final gesture = await tester.startGesture(tester.getCenter(pad));
    await gesture.moveBy(const Offset(30, 20));
    await gesture.moveBy(const Offset(30, -10));
    await gesture.moveBy(const Offset(30, 20));
    await gesture.up();
    final confirm = find.byKey(const Key('confirm-delivery'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(submission?.deliveryResult, 'Partially Delivered');
    expect(submission?.deliveredQuantities.single['qty'], 1.0);
  });

  testWidgets('failed delivery requires a reason but not a signature', (
    WidgetTester tester,
  ) async {
    ProofOfDeliverySubmission? submission;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: SignatureCaptureScreen(
          route: _route(),
          stop: _route().stops.single,
          eventId: 'pod-failed-001',
          onSubmit: (value) async {
            submission = value;
            return <String, dynamic>{'status': 'accepted'};
          },
        ),
      ),
    );

    await tester.tap(find.text('Failed'));
    await tester.pump();
    expect(find.byKey(const Key('pod-signature-pad')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('pod-failure-reason')),
      'Customer premises closed',
    );
    final confirm = find.byKey(const Key('confirm-delivery'));
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(submission?.deliveryResult, 'Failed');
    expect(submission?.failureReason, 'Customer premises closed');
    expect(submission?.signatureBase64, isEmpty);
  });
}

RouteDetail _route() => const RouteDetail(
  name: 'ROUTE-001',
  plan: 'PLAN-001',
  deliveryDate: '2026-08-27',
  status: 'Dispatched',
  vehicle: 'VAN-01',
  driver: 'DRIVER-01',
  stops: <RouteStop>[
    RouteStop(
      name: 'STOP-001',
      sequence: 1,
      customer: 'CUSTOMER-001',
      customerName: 'Harbour Market',
      phone: '79000000',
      status: 'Queued',
      instructions: '',
      deliveredNotes: '',
      amountDue: 74.5,
      documents: <RouteDocument>[
        RouteDocument(
          name: 'ROW-001',
          referenceType: 'Sales Order',
          referenceName: 'SO-001',
          deliveryStatus: 'Undelivered',
          paymentStatus: 'Unpaid',
          amountDue: 74.5,
          outstandingAmount: 74.5,
          items: <RouteOrderItem>[
            RouteOrderItem(
              salesOrder: 'SO-001',
              itemCode: 'ITEM-001',
              itemName: 'Sparkling Water',
              qty: 2,
              uom: 'Case',
            ),
          ],
        ),
      ],
    ),
  ],
);
