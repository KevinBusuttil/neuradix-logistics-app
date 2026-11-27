import 'package:flutter/material.dart';

import '../app/ops_controller.dart';
import '../app/ops_theme.dart';
import '../domain/models.dart';

class RouteLoadingScreen extends StatefulWidget {
  const RouteLoadingScreen({
    super.key,
    required this.controller,
    required this.routeName,
  });

  final OpsController controller;
  final String routeName;

  @override
  State<RouteLoadingScreen> createState() => _RouteLoadingScreenState();
}

class _RouteLoadingScreenState extends State<RouteLoadingScreen> {
  final scan = TextEditingController();
  final qty = TextEditingController(text: '1');
  RouteLoadManifest? manifest;
  String error = '';
  bool busy = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    scan.dispose();
    qty.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final result = await widget.controller.getLoadManifest(widget.routeName);
      if (mounted) setState(() => manifest = result);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _prepare() async {
    await _run(() => widget.controller.prepareLoadManifest(widget.routeName));
  }

  Future<void> _action(String action) async {
    await _run(
      () => widget.controller.runLoadAction(
        action: action,
        routeName: widget.routeName,
      ),
    );
  }

  Future<void> _run(Future<RouteLoadManifest> Function() action) async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final result = await action();
      if (mounted) setState(() => manifest = result);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _scan() async {
    final code = scan.text.trim();
    final quantity = double.tryParse(qty.text.trim()) ?? 0;
    if (code.isEmpty || quantity <= 0) return;
    scan.clear();
    try {
      await widget.controller.scanLoad(
        routeName: widget.routeName,
        code: code,
        qty: quantity,
      );
      await _load();
    } catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.controller.online
                  ? 'Scan rejected: $exception'
                  : 'Scan queued for replay: $exception',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Load ${widget.routeName}'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh manifest',
            onPressed: busy ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child:
            busy && manifest == null
                ? const Center(child: CircularProgressIndicator())
                : error.isNotEmpty && manifest == null
                ? _LoadError(message: error, onRetry: _load)
                : RouteLoadPanel(
                  manifest: manifest!,
                  busy: busy,
                  error: error,
                  scanController: scan,
                  quantityController: qty,
                  onScan: _scan,
                  onPrepare: _prepare,
                  onStart: () => _action('start'),
                  onComplete: () => _action('complete'),
                  onDispatch: () => _action('dispatch'),
                ),
      ),
    );
  }
}

class RouteLoadPanel extends StatelessWidget {
  const RouteLoadPanel({
    super.key,
    required this.manifest,
    required this.scanController,
    required this.quantityController,
    required this.onScan,
    required this.onPrepare,
    required this.onStart,
    required this.onComplete,
    required this.onDispatch,
    this.busy = false,
    this.error = '',
  });

  final RouteLoadManifest manifest;
  final TextEditingController scanController;
  final TextEditingController quantityController;
  final VoidCallback onScan;
  final VoidCallback onPrepare;
  final VoidCallback onStart;
  final VoidCallback onComplete;
  final VoidCallback onDispatch;
  final bool busy;
  final String error;

  @override
  Widget build(BuildContext context) {
    final canPrepare = manifest.status == 'Picked';
    final canStart = manifest.status == 'Picked' && manifest.lines.isNotEmpty;
    final loading = manifest.status == 'Loading';
    final canDispatch = manifest.status == 'Loaded';
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: const BorderSide(color: OpsColors.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 14,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        _LoadFact(
                          icon: Icons.local_shipping_outlined,
                          label:
                              manifest.vehicle.isEmpty
                                  ? 'Vehicle unassigned'
                                  : manifest.vehicle,
                          value:
                              manifest.driver.isEmpty
                                  ? 'Driver unassigned'
                                  : manifest.driver,
                        ),
                        _LoadFact(
                          icon: Icons.inventory_2_outlined,
                          label:
                              '${manifest.loadedQty.toStringAsFixed(0)} / ${manifest.totalQty.toStringAsFixed(0)} loaded',
                          value: '${manifest.lines.length} manifest lines',
                        ),
                        Chip(
                          avatar: const Icon(Icons.circle, size: 12),
                          label: Text(manifest.status),
                        ),
                      ],
                    ),
                  ),
                ),
                if (error.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  MaterialBanner(
                    content: Text(error),
                    actions: const <Widget>[],
                  ),
                ],
                const SizedBox(height: 16),
                if (loading)
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: const BorderSide(color: OpsColors.teal),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              key: const Key('load-scan-code'),
                              controller: scanController,
                              autofocus: true,
                              onSubmitted: (_) => onScan(),
                              decoration: const InputDecoration(
                                labelText: 'Scan barcode or enter item code',
                                prefixIcon: Icon(Icons.qr_code_scanner),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          SizedBox(
                            width: 100,
                            child: TextField(
                              key: const Key('load-scan-qty'),
                              controller: quantityController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Qty',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            key: const Key('record-load-scan'),
                            onPressed: busy ? null : onScan,
                            icon: const Icon(Icons.add_task),
                            label: const Text('Record'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: const BorderSide(color: OpsColors.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'Load manifest',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 12),
                        if (manifest.lines.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 36),
                            child: Text(
                              'Prepare the manifest after every Pick List has passed independent checking.',
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          for (final line in manifest.lines)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor:
                                    line.complete
                                        ? OpsColors.mint
                                        : OpsColors.amber.withValues(
                                          alpha: 0.3,
                                        ),
                                child: Icon(
                                  line.complete
                                      ? Icons.check
                                      : Icons.inventory_2_outlined,
                                ),
                              ),
                              title: Text(
                                line.itemName.isEmpty
                                    ? line.itemCode
                                    : line.itemName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${line.itemCode} · ${line.salesOrder}\n${line.barcodes.join(' · ')}',
                              ),
                              isThreeLine: line.barcodes.isNotEmpty,
                              trailing: Text(
                                '${line.loadedQty}/${line.qty} ${line.uom}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.end,
                  children: <Widget>[
                    if (canPrepare)
                      OutlinedButton.icon(
                        key: const Key('prepare-load-manifest'),
                        onPressed: busy ? null : onPrepare,
                        icon: const Icon(Icons.playlist_add_check),
                        label: Text(
                          manifest.lines.isEmpty
                              ? 'Prepare manifest'
                              : 'Refresh manifest',
                        ),
                      ),
                    if (canStart)
                      ElevatedButton.icon(
                        key: const Key('start-loading'),
                        onPressed: busy ? null : onStart,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start loading'),
                      ),
                    if (loading)
                      ElevatedButton.icon(
                        key: const Key('complete-loading'),
                        onPressed:
                            busy || !manifest.complete ? null : onComplete,
                        icon: const Icon(Icons.task_alt),
                        label: const Text('Complete loading'),
                      ),
                    if (canDispatch)
                      ElevatedButton.icon(
                        key: const Key('dispatch-route'),
                        onPressed: busy ? null : onDispatch,
                        icon: const Icon(Icons.local_shipping),
                        label: const Text('Dispatch route'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadFact extends StatelessWidget {
  const _LoadFact({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 290,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: OpsColors.mint.withValues(alpha: 0.3),
          child: Icon(icon, color: OpsColors.teal),
        ),
        title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(value),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
