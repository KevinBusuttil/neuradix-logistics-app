import 'package:flutter/material.dart';

import '../app/ops_branding.dart';
import '../app/ops_controller.dart';
import '../app/ops_theme.dart';
import '../domain/models.dart';
import 'route_delivery_screen.dart';
import 'route_loading_screen.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.builder);
  final String label;
  final IconData icon;
  final Widget Function() builder;
}

class OperationsShell extends StatefulWidget {
  const OperationsShell({super.key, required this.controller});

  final OpsController controller;

  @override
  State<OperationsShell> createState() => _OperationsShellState();
}

class _OperationsShellState extends State<OperationsShell> {
  int selectedIndex = 0;

  List<_Destination> get destinations {
    final features =
        widget.controller.bootstrap?.features ?? const OpsFeatures();
    return <_Destination>[
      _Destination(
        'Overview',
        Icons.space_dashboard_outlined,
        () => _Dashboard(controller: widget.controller),
      ),
      if (features.planning)
        _Destination(
          'Plan',
          Icons.route_outlined,
          () => _Planning(controller: widget.controller),
        ),
      if (features.picking)
        _Destination(
          'Pick',
          Icons.inventory_2_outlined,
          () => _PickQueue(controller: widget.controller, queue: 'available'),
        ),
      if (features.checking)
        _Destination(
          'Check',
          Icons.fact_check_outlined,
          () => _PickQueue(controller: widget.controller, queue: 'checking'),
        ),
      if (features.loading)
        _Destination(
          'Load',
          Icons.local_shipping_outlined,
          () => _Routes(controller: widget.controller, loadingMode: true),
        ),
      if (features.delivery)
        _Destination(
          'Routes',
          Icons.map_outlined,
          () => _Routes(controller: widget.controller),
        ),
      if (features.picking)
        _Destination(
          'Scanner',
          Icons.qr_code_scanner,
          () => _Scanner(controller: widget.controller),
        ),
      _Destination(
        'Settings',
        Icons.tune_outlined,
        () => _Settings(controller: widget.controller),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = destinations;
    if (selectedIndex >= items.length) selectedIndex = 0;
    final width = MediaQuery.sizeOf(context).width;
    if (width < 700) return _mobile(items);
    return _rail(items, extended: width >= 1180);
  }

  Widget _mobile(List<_Destination> items) {
    return Scaffold(
      appBar: AppBar(
        title: Text(items[selectedIndex].label),
        actions: <Widget>[
          _ConnectionBadge(controller: widget.controller),
          IconButton(
            onPressed: widget.controller.refreshAll,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      drawer: NavigationDrawer(
        selectedIndex: selectedIndex,
        onDestinationSelected: (int value) {
          setState(() => selectedIndex = value);
          Navigator.pop(context);
        },
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(28, 24, 20, 12),
            child: Text(
              OpsBranding.displayName,
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.8),
            ),
          ),
          for (final item in items)
            NavigationDrawerDestination(
              icon: Icon(item.icon),
              label: Text(item.label),
            ),
        ],
      ),
      body: _body(items[selectedIndex].builder()),
    );
  }

  Widget _rail(List<_Destination> items, {required bool extended}) {
    return Scaffold(
      body: Row(
        children: <Widget>[
          NavigationRail(
            extended: extended,
            minExtendedWidth: 220,
            selectedIndex: selectedIndex,
            onDestinationSelected:
                (int value) => setState(() => selectedIndex = value),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: _BrandMark(extended: extended),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: IconButton(
                    tooltip: 'Logout',
                    onPressed: widget.controller.logout,
                    icon: const Icon(Icons.logout),
                  ),
                ),
              ),
            ),
            destinations: <NavigationRailDestination>[
              for (final item in items)
                NavigationRailDestination(
                  icon: Icon(item.icon),
                  label: Text(item.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _body(items[selectedIndex].builder())),
        ],
      ),
    );
  }

  Widget _body(Widget content) {
    return Column(
      children: <Widget>[
        _TopBar(controller: widget.controller),
        if (widget.controller.error.isNotEmpty)
          MaterialBanner(
            content: Text(widget.controller.error),
            actions: <Widget>[
              TextButton(
                onPressed: widget.controller.clearError,
                child: const Text('Dismiss'),
              ),
            ],
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.controller.refreshAll,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: content,
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.extended});
  final bool extended;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: OpsColors.teal,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'C',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (extended) ...const <Widget>[
          SizedBox(width: 12),
          Text(
            OpsBranding.shortName,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
        ],
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller});
  final OpsController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: OpsColors.paper,
        border: Border(bottom: BorderSide(color: OpsColors.line)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Warehouse control',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  controller.bootstrap?.user ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _ConnectionBadge(controller: controller),
          const SizedBox(width: 10),
          IconButton(
            onPressed: controller.busy ? null : controller.refreshAll,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge({required this.controller});
  final OpsController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color:
            controller.online
                ? OpsColors.mint.withValues(alpha: 0.28)
                : OpsColors.amber.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        controller.online
            ? 'Live'
            : 'Offline · ${controller.pendingEvents} queued',
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.controller});
  final OpsController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Today at a glance',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Insight plans the routes. This app turns those plans into controlled warehouse and delivery work.',
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final columns =
                constraints.maxWidth >= 1000
                    ? 4
                    : constraints.maxWidth >= 560
                    ? 2
                    : 1;
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.75,
              children: <Widget>[
                _Metric(
                  'Transport plans',
                  '${controller.plans.length}',
                  Icons.route_outlined,
                  OpsColors.teal,
                ),
                _Metric(
                  'Available picks',
                  '${controller.availablePicks.length}',
                  Icons.inventory_2_outlined,
                  OpsColors.amber,
                ),
                _Metric(
                  'My active picks',
                  '${controller.myPicks.length}',
                  Icons.person_pin_circle_outlined,
                  const Color(0xFF4D7BA7),
                ),
                _Metric(
                  'Routes',
                  '${controller.routes.length}',
                  Icons.local_shipping_outlined,
                  const Color(0xFF7A6B9E),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _SectionCard(
          title: 'System boundary',
          child: const Text(
            'Transport planning and optimization are supplied by Insight. Stock and fulfillment lifecycle remain in ERPNext. CassarCamilleri Logistics never communicates with AX directly.',
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, this.icon, this.color);
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: OpsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 27,
                    ),
                  ),
                  Text(label),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Planning extends StatelessWidget {
  const _Planning({required this.controller});
  final OpsController controller;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Insight transport plans',
      action: ElevatedButton.icon(
        onPressed: () => _createPlan(context),
        icon: const Icon(Icons.add),
        label: const Text('New plan'),
      ),
      child:
          controller.plans.isEmpty
              ? const _Empty(
                icon: Icons.route_outlined,
                message:
                    'No transport plans yet. Create a plan for a delivery date, then use Insight to generate and optimize routes.',
              )
              : Column(
                children: <Widget>[
                  for (final plan in controller.plans)
                    _PlanRow(plan: plan, controller: controller),
                ],
              ),
    );
  }

  Future<void> _createPlan(BuildContext context) async {
    final date = TextEditingController(
      text: DateTime.now().toIso8601String().split('T').first,
    );
    final company = TextEditingController(
      text: controller.bootstrap?.defaults.company ?? '',
    );
    final warehouse = TextEditingController(
      text: controller.bootstrap?.defaults.sourceWarehouse ?? '',
    );
    final notes = TextEditingController();
    final create = await showDialog<bool>(
      context: context,
      builder:
          (BuildContext context) => AlertDialog(
            title: const Text('Create Insight plan'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    controller: date,
                    decoration: const InputDecoration(
                      labelText: 'Plan date (YYYY-MM-DD)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: company,
                    decoration: const InputDecoration(
                      labelText: 'ERPNext company',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: warehouse,
                    decoration: const InputDecoration(
                      labelText: 'Source warehouse',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notes,
                    decoration: const InputDecoration(
                      labelText: 'Planner notes',
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Create'),
              ),
            ],
          ),
    );
    if (create != true || !context.mounted) {
      return;
    }
    try {
      await controller.createPlan(
        planDate: date.text,
        company: company.text,
        sourceWarehouse: warehouse.text,
        notes: notes.text,
      );
    } catch (exception) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$exception')));
      }
    }
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.plan, required this.controller});
  final TransportPlanSummary plan;
  final OpsController controller;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE3EFEB),
        child: Icon(Icons.route_outlined),
      ),
      title: Text(
        plan.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${plan.planDate} · ${plan.company}\n'
        '${plan.warehouse} · ${plan.status} · '
        '${plan.routeCount} routes · ${plan.stopCount} stops',
      ),
      isThreeLine: true,
      trailing: IconButton(
        key: Key('manage-plan-${plan.name}'),
        tooltip: 'Preview routes and create Pick Lists',
        onPressed:
            () => showDialog<void>(
              context: context,
              builder:
                  (_) =>
                      _PlanWorkflowDialog(plan: plan, controller: controller),
            ),
        icon: const Icon(Icons.manage_accounts_outlined),
      ),
    );
  }
}

class _PlanWorkflowDialog extends StatefulWidget {
  const _PlanWorkflowDialog({required this.plan, required this.controller});

  final TransportPlanSummary plan;
  final OpsController controller;

  @override
  State<_PlanWorkflowDialog> createState() => _PlanWorkflowDialogState();
}

class _PlanWorkflowDialogState extends State<_PlanWorkflowDialog> {
  final instructions = TextEditingController();
  Map<String, dynamic>? preview;
  bool busy = false;
  bool routesApplied = false;
  bool enhance = false;
  String message = '';

  List<dynamic> get clusters =>
      (preview?['clusters'] as List?) ?? const <dynamic>[];

  @override
  void dispose() {
    instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warnings = (preview?['warnings'] as List?) ?? const <dynamic>[];
    return AlertDialog(
      title: Text('Plan ${widget.plan.name}'),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '${widget.plan.planDate} · ${widget.plan.company}\n'
                '${widget.plan.routeCount} routes · ${widget.plan.stopCount} stops',
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('route-planner-instructions'),
                controller: instructions,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Optional route constraints',
                  hintText: 'For example: keep Gozo stops on one vehicle',
                  prefixIcon: Icon(Icons.auto_awesome_outlined),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Enhance routes after confirmation'),
                subtitle: const Text(
                  'Ask Insight to optimize the confirmed route clusters.',
                ),
                value: enhance,
                onChanged:
                    busy ? null : (value) => setState(() => enhance = value),
              ),
              if (preview != null) ...<Widget>[
                const Divider(height: 28),
                Text(
                  '${preview!['total_stops'] ?? 0} stops in '
                  '${clusters.length} proposed routes',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final dynamic rawCluster in clusters)
                  _RouteClusterPreview(
                    cluster: Map<String, dynamic>.from(rawCluster as Map),
                  ),
                for (final warning in warnings)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Warning: $warning',
                      style: const TextStyle(color: Color(0xFF825B00)),
                    ),
                  ),
              ],
              if (message.isNotEmpty) ...<Widget>[
                const SizedBox(height: 14),
                Text(message, key: const Key('plan-workflow-message')),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (widget.plan.routeCount > 0 || routesApplied)
          OutlinedButton.icon(
            key: const Key('create-plan-pick-lists'),
            onPressed: busy ? null : _createPickLists,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Create Pick Lists'),
          ),
        OutlinedButton.icon(
          key: const Key('preview-plan-routes'),
          onPressed: busy ? null : _preview,
          icon: const Icon(Icons.route_outlined),
          label: const Text('Preview routes'),
        ),
        if (clusters.isNotEmpty &&
            !routesApplied &&
            widget.plan.routeCount == 0)
          ElevatedButton.icon(
            key: const Key('apply-plan-routes'),
            onPressed: busy ? null : _apply,
            icon: const Icon(Icons.check_circle_outline),
            label: const Text('Confirm routes'),
          ),
      ],
    );
  }

  Future<void> _preview() async {
    await _run(() async {
      preview = await widget.controller.previewPlanRoutes(
        planName: widget.plan.name,
        instructions: instructions.text.trim(),
      );
      message =
          clusters.isEmpty
              ? 'Insight found no eligible Sales Orders for this plan date.'
              : 'Review the proposal, then confirm the routes.';
    });
  }

  Future<void> _apply() async {
    await _run(() async {
      final result = await widget.controller.applyPlanRoutes(
        planName: widget.plan.name,
        clusters: clusters,
        enhance: enhance,
      );
      final created = (result['created_routes'] as List?) ?? const <dynamic>[];
      routesApplied = true;
      message = '${created.length} route(s) created. Create Pick Lists next.';
    });
  }

  Future<void> _createPickLists() async {
    await _run(() async {
      final result = await widget.controller.createPlanPickLists(
        widget.plan.name,
      );
      message = '${result['created_count'] ?? 0} Pick List(s) are ready.';
    });
  }

  Future<void> _run(Future<void> Function() operation) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await operation();
    } catch (exception) {
      message = '$exception';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class _RouteClusterPreview extends StatelessWidget {
  const _RouteClusterPreview({required this.cluster});

  final Map<String, dynamic> cluster;

  @override
  Widget build(BuildContext context) {
    final zones = ((cluster['zones'] as List?) ?? const <dynamic>[]).join(', ');
    final routeNumber = ((cluster['cluster_idx'] as num?)?.toInt() ?? 0) + 1;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(child: Icon(Icons.local_shipping_outlined)),
      title: Text(
        'Route $routeNumber · '
        '${cluster['stop_count'] ?? 0} stops',
      ),
      subtitle: Text(
        '${cluster['vehicle'] ?? 'Vehicle unassigned'} · '
        '${cluster['driver'] ?? 'Driver unassigned'}'
        '${zones.isEmpty ? '' : '\nZones: $zones'}',
      ),
    );
  }
}

class _PickQueue extends StatefulWidget {
  const _PickQueue({required this.controller, required this.queue});
  final OpsController controller;
  final String queue;

  @override
  State<_PickQueue> createState() => _PickQueueState();
}

class _PickQueueState extends State<_PickQueue> {
  bool mine = false;

  @override
  Widget build(BuildContext context) {
    final checking = widget.queue == 'checking';
    final rows =
        checking
            ? widget.controller.checkingPicks
            : mine
            ? widget.controller.myPicks
            : widget.controller.availablePicks;
    return _SectionCard(
      title: checking ? 'Ready for independent check' : 'Pick List queue',
      action:
          checking
              ? null
              : SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment(value: false, label: Text('Available')),
                  ButtonSegment(value: true, label: Text('Mine')),
                ],
                selected: <bool>{mine},
                onSelectionChanged:
                    (Set<bool> values) => setState(() => mine = values.first),
              ),
      child:
          rows.isEmpty
              ? _Empty(
                icon:
                    checking
                        ? Icons.fact_check_outlined
                        : Icons.inventory_2_outlined,
                message:
                    checking
                        ? 'No completed picks are waiting for checking.'
                        : 'No Pick Lists in this queue.',
              )
              : Column(
                children: <Widget>[
                  for (final row in rows)
                    _PickRow(
                      summary: row,
                      controller: widget.controller,
                      claimable: !checking && !mine,
                      checking: checking,
                    ),
                ],
              ),
    );
  }
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.summary,
    required this.controller,
    required this.claimable,
    required this.checking,
  });
  final PickListSummary summary;
  final OpsController controller;
  final bool claimable;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: OpsColors.line),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: OpsColors.mint.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${(summary.progress * 100).round()}%',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      summary.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      summary.customer.isEmpty
                          ? 'Multi-customer pick'
                          : summary.customer,
                    ),
                    Text(
                      '${summary.lineCount} lines · ${summary.pickedQty}/${summary.totalQty} picked',
                    ),
                  ],
                ),
              ),
              if (claimable)
                OutlinedButton(
                  onPressed: () => controller.claim(summary.name),
                  child: const Text('Claim'),
                )
              else
                const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    try {
      final detail = await controller.getPickList(summary.name);
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder:
              (_) => _PickDialog(
                detail: detail,
                controller: controller,
                checkingMode: checking,
              ),
        );
      }
    } catch (exception) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$exception')));
      }
    }
  }
}

class _PickDialog extends StatefulWidget {
  const _PickDialog({
    required this.detail,
    required this.controller,
    required this.checkingMode,
  });
  final PickListDetail detail;
  final OpsController controller;
  final bool checkingMode;

  @override
  State<_PickDialog> createState() => _PickDialogState();
}

class _PickDialogState extends State<_PickDialog> {
  final scan = TextEditingController();
  final checkNotes = TextEditingController();
  late PickListDetail detail;

  @override
  void initState() {
    super.initState();
    detail = widget.detail;
  }

  @override
  void dispose() {
    scan.dispose();
    checkNotes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(detail.name),
      content: SizedBox(
        width: 720,
        height: MediaQuery.sizeOf(context).height * 0.65,
        child: Column(
          children: <Widget>[
            if (widget.checkingMode) ...<Widget>[
              TextField(
                key: const Key('checking-notes'),
                controller: checkNotes,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Checker notes or rejection reason',
                  prefixIcon: Icon(Icons.fact_check_outlined),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Picker: ${detail.picker} · Check: ${detail.checkingStatus}',
              ),
            ] else
              TextField(
                controller: scan,
                autofocus: true,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Scan item barcode or enter item code',
                  prefixIcon: Icon(Icons.qr_code_scanner),
                ),
              ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: detail.lines.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, int index) {
                  final line = detail.lines[index];
                  return ListTile(
                    title: Text(
                      line.itemName.isEmpty ? line.itemCode : line.itemName,
                    ),
                    subtitle: Text(
                      '${line.itemCode} · ${line.warehouse}\n${line.barcodes.join(' · ')}',
                    ),
                    trailing: Text(
                      '${line.pickedQty}/${line.qty} ${line.uom}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (widget.checkingMode && detail.checker.isEmpty)
          ElevatedButton.icon(
            key: const Key('claim-check'),
            onPressed: () => _review('claim'),
            icon: const Icon(Icons.assignment_ind_outlined),
            label: const Text('Claim check'),
          )
        else if (widget.checkingMode &&
            detail.checker == widget.controller.bootstrap?.user) ...<Widget>[
          OutlinedButton.icon(
            key: const Key('reject-check'),
            onPressed: () => _review('reject'),
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reject to picker'),
          ),
          ElevatedButton.icon(
            key: const Key('approve-check'),
            onPressed: () => _review('approve'),
            icon: const Icon(Icons.verified),
            label: const Text('Approve check'),
          ),
        ] else if (!widget.checkingMode)
          ElevatedButton.icon(
            onPressed: () async {
              await widget.controller.finalize(detail.name);
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.check),
            label: const Text('Finalize for checking'),
          ),
      ],
    );
  }

  Future<void> _submit() async {
    final code = scan.text.trim();
    if (code.isEmpty) {
      return;
    }
    scan.clear();
    try {
      await widget.controller.scan(pickList: detail.name, code: code);
      final refreshed = await widget.controller.getPickList(detail.name);
      if (mounted) setState(() => detail = refreshed);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Recorded $code')));
      }
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.controller.online
                  ? 'Scan rejected: $exception'
                  : 'Queued offline: $exception',
            ),
          ),
        );
      }
    }
  }

  Future<void> _review(String action) async {
    if (action == 'reject' && checkNotes.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a rejection reason first.')),
      );
      return;
    }
    try {
      await widget.controller.reviewPick(
        action: action,
        name: detail.name,
        notes: checkNotes.text.trim(),
      );
      if (mounted) Navigator.pop(context);
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$exception')));
      }
    }
  }
}

class _Routes extends StatelessWidget {
  const _Routes({required this.controller, this.loadingMode = false});
  final OpsController controller;
  final bool loadingMode;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: loadingMode ? 'Vehicle loading board' : 'Delivery routes',
      child:
          controller.routes.isEmpty
              ? _Empty(
                icon:
                    loadingMode
                        ? Icons.local_shipping_outlined
                        : Icons.map_outlined,
                message: 'No Insight routes are available.',
              )
              : Column(
                children: <Widget>[
                  for (final route in controller.routes)
                    ListTile(
                      onTap:
                          () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder:
                                  (_) =>
                                      loadingMode
                                          ? RouteLoadingScreen(
                                            controller: controller,
                                            routeName: route.name,
                                          )
                                          : RouteDetailScreen(
                                            controller: controller,
                                            routeName: route.name,
                                          ),
                            ),
                          ),
                      leading: const CircleAvatar(
                        child: Icon(Icons.local_shipping_outlined),
                      ),
                      title: Text(
                        route.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${route.deliveryDate} · ${route.plan}\n${route.driver.isEmpty ? 'Driver unassigned' : route.driver} · ${route.vehicle.isEmpty ? 'Vehicle unassigned' : route.vehicle}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            '${route.deliveredStops}/${route.stopCount}\n${route.status}',
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                ],
              ),
    );
  }
}

class _Scanner extends StatelessWidget {
  const _Scanner({required this.controller});
  final OpsController controller;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Scanner station',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'USB, Bluetooth, and ProGlove scanners can operate in keyboard mode. Open an assigned Pick List and keep the scan field focused.',
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _Capability(label: 'Keyboard wedge', active: true),
              _Capability(label: 'Offline queue', active: true),
              _Capability(label: 'Camera adapter', active: false),
              _Capability(label: 'Native ProGlove adapter', active: false),
            ],
          ),
        ],
      ),
    );
  }
}

class _Capability extends StatelessWidget {
  const _Capability({required this.label, required this.active});
  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(active ? Icons.check_circle : Icons.schedule, size: 18),
      label: Text(label),
    );
  }
}

class _Settings extends StatelessWidget {
  const _Settings({required this.controller});
  final OpsController controller;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Device and session',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('Backend'),
            subtitle: Text(controller.session?.baseUrl ?? ''),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Signed in as'),
            subtitle: Text(controller.bootstrap?.user ?? ''),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: const Text('Offline event queue'),
            subtitle: Text('${controller.pendingEvents} pending events'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: controller.logout,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out and change backend'),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.action});
  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: OpsColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (action != null) action!,
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 54),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 48, color: OpsColors.teal),
          const SizedBox(height: 14),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
