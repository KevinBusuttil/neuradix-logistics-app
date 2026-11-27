import 'package:flutter/material.dart';

import '../ui/login_screen.dart';
import '../ui/operations_shell.dart';
import 'ops_branding.dart';
import 'ops_controller.dart';
import 'ops_theme.dart';

class CassarOpsApp extends StatefulWidget {
  const CassarOpsApp({super.key, this.controller});

  final OpsController? controller;

  @override
  State<CassarOpsApp> createState() => _CassarOpsAppState();
}

class _CassarOpsAppState extends State<CassarOpsApp> {
  late final OpsController controller;

  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? OpsController();
    controller.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: OpsBranding.displayName,
      debugShowCheckedModeBanner: false,
      theme: buildOpsTheme(),
      home: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, Widget? child) {
          return switch (controller.stage) {
            OpsStage.loading => const _StartupView(),
            OpsStage.login => LoginScreen(controller: controller),
            OpsStage.ready => OperationsShell(controller: controller),
          };
        },
      ),
    );
  }
}

class _StartupView extends StatelessWidget {
  const _StartupView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
