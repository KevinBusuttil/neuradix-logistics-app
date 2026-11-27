import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neuradix_cassar_ops/src/app/ops_controller.dart';
import 'package:neuradix_cassar_ops/src/app/ops_theme.dart';
import 'package:neuradix_cassar_ops/src/domain/models.dart';
import 'package:neuradix_cassar_ops/src/ui/login_screen.dart';
import 'package:neuradix_cassar_ops/src/ui/operations_shell.dart';

void main() {
  testWidgets('login exposes configurable backend and credentials', (
    WidgetTester tester,
  ) async {
    final controller = OpsController();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: LoginScreen(controller: controller),
      ),
    );

    expect(find.byKey(const Key('backend-url')), findsOneWidget);
    expect(find.byKey(const Key('username')), findsOneWidget);
    expect(find.byKey(const Key('password')), findsOneWidget);
    expect(find.byKey(const Key('sign-in')), findsOneWidget);
    expect(find.text('CassarCamilleri Logistics'), findsOneWidget);
    final backendField = tester.widget<TextField>(
      find.byKey(const Key('backend-url')),
    );
    expect(backendField.controller?.text, 'http://10.0.2.2:8008');
  });

  testWidgets('tablet and desktop render role-driven navigation rail', (
    WidgetTester tester,
  ) async {
    final controller =
        OpsController()
          ..bootstrap = const OpsBootstrap(
            user: 'manager@example.com',
            roles: <String>['Dispatcher'],
            features: OpsFeatures(
              planning: true,
              picking: true,
              checking: true,
              loading: true,
              delivery: true,
            ),
            insightCapabilities: <String, bool>{'transport_planning': true},
          );
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: OperationsShell(controller: controller),
      ),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Pick'), findsOneWidget);
    expect(find.text('Check'), findsOneWidget);
    expect(find.text('Load'), findsOneWidget);
    expect(find.text('Routes'), findsWidgets);
  });

  testWidgets('phone layout uses a drawer instead of a permanent rail', (
    WidgetTester tester,
  ) async {
    final controller =
        OpsController()
          ..bootstrap = const OpsBootstrap(
            user: 'picker@example.com',
            roles: <String>['Cassar Picker'],
            features: OpsFeatures(picking: true),
            insightCapabilities: <String, bool>{'picking_hub': true},
          );
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: OperationsShell(controller: controller),
      ),
    );

    expect(find.byType(NavigationRail), findsNothing);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.drawer, isA<NavigationDrawer>());
  });

  testWidgets('planner can open the route and Pick List workflow', (
    WidgetTester tester,
  ) async {
    final controller =
        OpsController()
          ..bootstrap = const OpsBootstrap(
            user: 'planner@example.com',
            roles: <String>['Dispatcher'],
            features: OpsFeatures(planning: true),
            insightCapabilities: <String, bool>{'transport_planning': true},
          )
          ..plans = const <TransportPlanSummary>[
            TransportPlanSummary(
              name: 'PLAN-001',
              planDate: '2026-09-03',
              status: 'Planned',
              company: 'CassarCamilleri',
              warehouse: 'Stores - CC',
              routeCount: 1,
              stopCount: 2,
            ),
          ];
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildOpsTheme(),
        home: OperationsShell(controller: controller),
      ),
    );
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('manage-plan-PLAN-001')));
    await tester.pumpAndSettle();

    expect(find.text('Plan PLAN-001'), findsOneWidget);
    expect(find.byKey(const Key('preview-plan-routes')), findsOneWidget);
    expect(find.byKey(const Key('create-plan-pick-lists')), findsOneWidget);
    expect(find.byKey(const Key('route-planner-instructions')), findsOneWidget);
  });

  testWidgets(
    'new plan uses backend-configured company and warehouse defaults',
    (WidgetTester tester) async {
      final controller =
          OpsController()
            ..bootstrap = const OpsBootstrap(
              user: 'planner@example.com',
              roles: <String>['Dispatcher'],
              features: OpsFeatures(planning: true),
              insightCapabilities: <String, bool>{'transport_planning': true},
              defaults: OperationsDefaults(
                company: 'Cassar Ltd',
                sourceWarehouse: 'Stores - CC',
              ),
            );
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildOpsTheme(),
          home: OperationsShell(controller: controller),
        ),
      );
      await tester.tap(find.text('Plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New plan'));
      await tester.pumpAndSettle();

      final fields =
          tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(
        fields.any((field) => field.controller?.text == 'Cassar Ltd'),
        isTrue,
      );
      expect(
        fields.any((field) => field.controller?.text == 'Stores - CC'),
        isTrue,
      );
    },
  );
}
