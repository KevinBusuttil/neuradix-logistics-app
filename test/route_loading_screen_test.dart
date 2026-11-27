import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neuradix_cassar_ops/src/app/ops_theme.dart';
import 'package:neuradix_cassar_ops/src/domain/models.dart';
import 'package:neuradix_cassar_ops/src/ui/route_loading_screen.dart';

void main() {
  testWidgets(
    'loading panel exposes scan controls and blocks incomplete completion',
    (WidgetTester tester) async {
      final scan = TextEditingController();
      final qty = TextEditingController(text: '1');
      addTearDown(scan.dispose);
      addTearDown(qty.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildOpsTheme(),
          home: Scaffold(
            body: RouteLoadPanel(
              manifest: _manifest(status: 'Loading', loadedQty: 1),
              scanController: scan,
              quantityController: qty,
              onScan: () {},
              onPrepare: () {},
              onStart: () {},
              onComplete: () {},
              onDispatch: () {},
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('load-scan-code')), findsOneWidget);
      expect(find.byKey(const Key('record-load-scan')), findsOneWidget);
      final complete = tester.widget<ElevatedButton>(
        find.byKey(const Key('complete-loading')),
      );
      expect(complete.onPressed, isNull);
      expect(find.text('1.0/3.0 Case'), findsOneWidget);
    },
  );

  testWidgets('loaded manifest exposes dispatch', (WidgetTester tester) async {
    final scan = TextEditingController();
    final qty = TextEditingController(text: '1');
    addTearDown(scan.dispose);
    addTearDown(qty.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: Scaffold(
          body: RouteLoadPanel(
            manifest: _manifest(status: 'Loaded', loadedQty: 3),
            scanController: scan,
            quantityController: qty,
            onScan: () {},
            onPrepare: () {},
            onStart: () {},
            onComplete: () {},
            onDispatch: () {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('dispatch-route')), findsOneWidget);
    expect(find.byKey(const Key('load-scan-code')), findsNothing);
  });

  testWidgets('loading controls fit a phone viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final scan = TextEditingController();
    final qty = TextEditingController(text: '1');
    addTearDown(scan.dispose);
    addTearDown(qty.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: Scaffold(
          body: RouteLoadPanel(
            manifest: _manifest(status: 'Loading', loadedQty: 1),
            scanController: scan,
            quantityController: qty,
            onScan: () {},
            onPrepare: () {},
            onStart: () {},
            onComplete: () {},
            onDispatch: () {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('record-load-scan')), findsOneWidget);
  });
}

RouteLoadManifest _manifest({
  required String status,
  required double loadedQty,
}) => RouteLoadManifest(
  routeName: 'ROUTE-001',
  status: status,
  vehicle: 'VAN-01',
  driver: 'DRIVER-01',
  transitWarehouse: 'VAN-01 - TRANSIT',
  lines: <LoadManifestLine>[
    LoadManifestLine(
      name: 'LINE-001',
      itemCode: 'ITEM-001',
      itemName: 'Sparkling Water',
      salesOrder: 'SO-001',
      stop: 'STOP-001',
      warehouse: 'Stores - CC',
      uom: 'Case',
      qty: 3,
      loadedQty: loadedQty,
      status: loadedQty >= 3 ? 'Picked' : 'Partially Picked',
      barcodes: const <String>['5902608260013'],
    ),
  ],
);
