import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../app/ops_controller.dart';
import '../app/ops_theme.dart';
import '../domain/models.dart';

class RouteDetailScreen extends StatefulWidget {
  const RouteDetailScreen({
    super.key,
    required this.controller,
    required this.routeName,
  });

  final OpsController controller;
  final String routeName;

  @override
  State<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends State<RouteDetailScreen> {
  RouteDetail? route;
  String error = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final result = await widget.controller.getRoute(widget.routeName);
      if (mounted) setState(() => route = result);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routeName),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh route',
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child:
            loading
                ? const Center(child: CircularProgressIndicator())
                : error.isNotEmpty
                ? _RouteError(message: error, onRetry: _load)
                : _content(route!),
      ),
    );
  }

  Widget _content(RouteDetail detail) {
    final completed =
        detail.stops.where((RouteStop stop) => stop.isTerminal).length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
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
                      spacing: 24,
                      runSpacing: 14,
                      alignment: WrapAlignment.spaceBetween,
                      children: <Widget>[
                        _RouteFact(
                          icon: Icons.route_outlined,
                          label: detail.plan,
                          value: detail.deliveryDate,
                        ),
                        _RouteFact(
                          icon: Icons.local_shipping_outlined,
                          label:
                              detail.vehicle.isEmpty
                                  ? 'Vehicle unassigned'
                                  : detail.vehicle,
                          value:
                              detail.driver.isEmpty
                                  ? 'Driver unassigned'
                                  : detail.driver,
                        ),
                        _RouteFact(
                          icon: Icons.task_alt,
                          label:
                              '$completed/${detail.stops.length} stops completed',
                          value: detail.status,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Delivery stops',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                for (final stop in detail.stops) ...<Widget>[
                  _RouteStopCard(
                    stop: stop,
                    deliveryEnabled:
                        widget.controller.bootstrap?.features.delivery ==
                            true &&
                        const <String>{
                          'Dispatched',
                          'Invoiced',
                        }.contains(detail.status),
                    onCapture: () => _capture(detail, stop),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _capture(RouteDetail detail, RouteStop stop) async {
    final eventId = widget.controller.newDeliveryEventId(
      detail.name,
      stop.name,
    );
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder:
            (_) => SignatureCaptureScreen(
              route: detail,
              stop: stop,
              eventId: eventId,
              requirements:
                  widget.controller.bootstrap?.deliveryRequirements ??
                  const DeliveryRequirements(),
              onSubmit: (ProofOfDeliverySubmission submission) {
                return widget.controller.submitProofOfDelivery(
                  eventId: submission.eventId,
                  routeName: submission.routeName,
                  stopName: submission.stopName,
                  recipientName: submission.recipientName,
                  signatureBase64: submission.signatureBase64,
                  deliveryResult: submission.deliveryResult,
                  deliveredQuantities: submission.deliveredQuantities,
                  failureReason: submission.failureReason,
                  photoBase64: submission.photoBase64,
                  latitude: submission.latitude,
                  longitude: submission.longitude,
                  collectionAmount: submission.collectionAmount,
                  collectionMode: submission.collectionMode,
                  collectionReference: submission.collectionReference,
                  notes: submission.notes,
                );
              },
            ),
      ),
    );
    if (completed == true) await _load();
  }
}

class _RouteFact extends StatelessWidget {
  const _RouteFact({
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
      width: 250,
      child: Row(
        children: <Widget>[
          CircleAvatar(
            backgroundColor: OpsColors.mint.withValues(alpha: 0.3),
            child: Icon(icon, color: OpsColors.teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(value),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteStopCard extends StatelessWidget {
  const _RouteStopCard({
    required this.stop,
    required this.deliveryEnabled,
    required this.onCapture,
  });

  final RouteStop stop;
  final bool deliveryEnabled;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: stop.isTerminal ? OpsColors.mint : OpsColors.line,
          width: stop.isTerminal ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CircleAvatar(
                  backgroundColor:
                      stop.isTerminal
                          ? OpsColors.mint
                          : OpsColors.amber.withValues(alpha: 0.35),
                  child: Text(
                    '${stop.sequence}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        stop.customerName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${stop.customer}${stop.phone.isEmpty ? '' : ' · ${stop.phone}'}',
                      ),
                    ],
                  ),
                ),
                Chip(
                  avatar: Icon(
                    stop.isTerminal ? Icons.check_circle : Icons.schedule,
                    size: 18,
                  ),
                  label: Text(stop.status),
                ),
              ],
            ),
            if (stop.instructions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(stop.instructions),
            ],
            const SizedBox(height: 14),
            for (final document in stop.documents)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text(
                  '${document.referenceType} ${document.referenceName}',
                ),
                subtitle: Text(
                  '${document.deliveryStatus} · ${document.paymentStatus}',
                ),
                trailing: Text('EUR ${document.amountDue.toStringAsFixed(2)}'),
              ),
            if (stop.isTerminal && stop.deliveredNotes.isNotEmpty)
              Text('Delivery note: ${stop.deliveredNotes}'),
            if (!stop.isTerminal && deliveryEnabled) ...<Widget>[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  key: Key('capture-signature-${stop.name}'),
                  onPressed: onCapture,
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: const Text('Record delivery outcome'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ProofOfDeliverySubmission {
  const ProofOfDeliverySubmission({
    required this.eventId,
    required this.routeName,
    required this.stopName,
    required this.recipientName,
    required this.signatureBase64,
    required this.notes,
    required this.deliveryResult,
    required this.deliveredQuantities,
    required this.failureReason,
    required this.photoBase64,
    required this.latitude,
    required this.longitude,
    required this.collectionAmount,
    required this.collectionMode,
    required this.collectionReference,
  });

  final String eventId;
  final String routeName;
  final String stopName;
  final String recipientName;
  final String signatureBase64;
  final String notes;
  final String deliveryResult;
  final List<Map<String, dynamic>> deliveredQuantities;
  final String failureReason;
  final String photoBase64;
  final double? latitude;
  final double? longitude;
  final double collectionAmount;
  final String collectionMode;
  final String collectionReference;
}

class SignatureCaptureScreen extends StatefulWidget {
  const SignatureCaptureScreen({
    super.key,
    required this.route,
    required this.stop,
    required this.eventId,
    required this.onSubmit,
    this.requirements = const DeliveryRequirements(),
    this.signatureEncoder,
  });

  final RouteDetail route;
  final RouteStop stop;
  final String eventId;
  final DeliveryRequirements requirements;
  final Future<Map<String, dynamic>> Function(ProofOfDeliverySubmission)
  onSubmit;
  final Future<Uint8List> Function(GlobalKey boundaryKey)? signatureEncoder;

  @override
  State<SignatureCaptureScreen> createState() => _SignatureCaptureScreenState();
}

class _SignatureCaptureScreenState extends State<SignatureCaptureScreen> {
  final recipient = TextEditingController();
  final notes = TextEditingController();
  final failureReason = TextEditingController();
  final collectionAmount = TextEditingController();
  final collectionReference = TextEditingController();
  final signature = SignatureController();
  final signatureBoundary = GlobalKey();
  final imagePicker = ImagePicker();
  final Map<String, TextEditingController> deliveredQty =
      <String, TextEditingController>{};
  String deliveryResult = 'Delivered';
  String collectionMode = 'Cash';
  String photoBase64 = '';
  double? latitude;
  double? longitude;
  bool submitting = false;
  bool collectingLocation = false;

  List<RouteOrderItem> get orderItems {
    final items = <String, RouteOrderItem>{};
    for (final document in widget.stop.documents) {
      for (final item in document.items) {
        items['${item.salesOrder}:${item.itemCode}'] = item;
      }
    }
    return items.values.toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    for (final item in orderItems) {
      deliveredQty['${item.salesOrder}:${item.itemCode}'] =
          TextEditingController(text: '${item.qty}');
    }
  }

  @override
  void dispose() {
    recipient.dispose();
    notes.dispose();
    failureReason.dispose();
    collectionAmount.dispose();
    collectionReference.dispose();
    for (final controller in deliveredQty.values) {
      controller.dispose();
    }
    signature.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Proof of delivery')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: const BorderSide(color: OpsColors.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: OpsColors.mint.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(Icons.local_shipping_outlined),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    widget.stop.customerName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    '${widget.route.name} · Stop ${widget.stop.sequence} · ${widget.stop.documents.length} order(s)',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Delivery result',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: <Widget>[
                            for (final result in const <String>[
                              'Delivered',
                              'Partially Delivered',
                              'Failed',
                            ])
                              ChoiceChip(
                                key: Key('delivery-result-$result'),
                                label: Text(result),
                                selected: deliveryResult == result,
                                showCheckmark: false,
                                onSelected:
                                    submitting
                                        ? null
                                        : (_) => setState(
                                          () => deliveryResult = result,
                                        ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (deliveryResult == 'Failed')
                          TextField(
                            key: const Key('pod-failure-reason'),
                            controller: failureReason,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Failure reason',
                              prefixIcon: Icon(Icons.report_problem_outlined),
                            ),
                          )
                        else
                          TextField(
                            key: const Key('pod-recipient-name'),
                            controller: recipient,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Recipient name',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                        if (deliveryResult ==
                            'Partially Delivered') ...<Widget>[
                          const SizedBox(height: 18),
                          Text(
                            'Delivered quantities',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          if (orderItems.isEmpty)
                            const Text(
                              'No Sales Order item lines are available for this stop. Refresh the route before recording a partial delivery.',
                            )
                          else
                            for (final item in orderItems)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            item.itemName.isEmpty
                                                ? item.itemCode
                                                : item.itemName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            '${item.salesOrder} · Ordered ${item.qty} ${item.uom}',
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: 120,
                                      child: TextField(
                                        key: Key(
                                          'delivered-qty-${item.salesOrder}-${item.itemCode}',
                                        ),
                                        controller:
                                            deliveredQty['${item.salesOrder}:${item.itemCode}'],
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: InputDecoration(
                                          labelText: item.uom,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          key: const Key('pod-notes'),
                          controller: notes,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Delivery notes (optional)',
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Delivery evidence',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: <Widget>[
                            OutlinedButton.icon(
                              key: const Key('attach-delivery-photo'),
                              onPressed: submitting ? null : _choosePhotoSource,
                              icon: Icon(
                                photoBase64.isEmpty
                                    ? Icons.add_a_photo_outlined
                                    : Icons.check_circle,
                              ),
                              label: Text(
                                photoBase64.isEmpty
                                    ? 'Add photo'
                                    : 'Photo attached',
                              ),
                            ),
                            OutlinedButton.icon(
                              key: const Key('capture-delivery-location'),
                              onPressed:
                                  submitting || collectingLocation
                                      ? null
                                      : _captureLocation,
                              icon:
                                  collectingLocation
                                      ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                      : Icon(
                                        latitude == null
                                            ? Icons.my_location
                                            : Icons.location_on,
                                      ),
                              label: Text(
                                latitude == null
                                    ? 'Capture GPS'
                                    : '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}',
                              ),
                            ),
                          ],
                        ),
                        if (deliveryResult != 'Failed') ...<Widget>[
                          const SizedBox(height: 22),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  'Customer signature',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: submitting ? null : signature.clear,
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Clear'),
                              ),
                            ],
                          ),
                          const Text(
                            'Sign inside the box using a finger, stylus, or mouse.',
                          ),
                          const SizedBox(height: 10),
                          RepaintBoundary(
                            key: signatureBoundary,
                            child: Container(
                              height: 240,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: OpsColors.teal,
                                  width: 2,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: SignaturePad(
                                key: const Key('pod-signature-pad'),
                                controller: signature,
                              ),
                            ),
                          ),
                        ],
                        if (deliveryResult != 'Failed' &&
                            widget
                                .requirements
                                .enableDriverCollections) ...<Widget>[
                          const SizedBox(height: 22),
                          Text(
                            'Customer collection (optional)',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final narrow = constraints.maxWidth < 760;
                              final amount = TextField(
                                key: const Key('pod-collection-amount'),
                                controller: collectionAmount,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Amount collected',
                                  prefixText: 'EUR ',
                                ),
                              );
                              final mode = DropdownButtonFormField<String>(
                                value: collectionMode,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Payment mode',
                                ),
                                items: const <String>[
                                      'Cash',
                                      'Card',
                                      'Bank Transfer',
                                    ]
                                    .map(
                                      (value) => DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(value),
                                      ),
                                    )
                                    .toList(growable: false),
                                onChanged:
                                    submitting
                                        ? null
                                        : (value) => setState(
                                          () =>
                                              collectionMode = value ?? 'Cash',
                                        ),
                              );
                              final reference = TextField(
                                controller: collectionReference,
                                decoration: const InputDecoration(
                                  labelText: 'Reference (optional)',
                                ),
                              );
                              if (narrow) {
                                return Column(
                                  children: <Widget>[
                                    amount,
                                    const SizedBox(height: 10),
                                    mode,
                                    const SizedBox(height: 10),
                                    reference,
                                  ],
                                );
                              }
                              return Row(
                                children: <Widget>[
                                  Expanded(child: amount),
                                  const SizedBox(width: 10),
                                  Expanded(child: mode),
                                  const SizedBox(width: 10),
                                  Expanded(child: reference),
                                ],
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          key: const Key('confirm-delivery'),
                          onPressed: submitting ? null : _submit,
                          icon:
                              submitting
                                  ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                  : const Icon(Icons.verified_outlined),
                          label: Text(
                            submitting
                                ? 'Saving delivery...'
                                : deliveryResult == 'Failed'
                                ? 'Record failed delivery'
                                : 'Confirm delivery',
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Evidence is stored privately with the route, stop, driver, device, and delivery timestamp.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final recipientName = recipient.text.trim();
    if (deliveryResult != 'Failed' && recipientName.isEmpty) {
      _message('Enter the name of the person receiving the order.');
      return;
    }
    if (deliveryResult == 'Failed' && failureReason.text.trim().isEmpty) {
      _message('Enter why this delivery could not be completed.');
      return;
    }
    if (deliveryResult != 'Failed' &&
        widget.requirements.requireSignature &&
        !signature.hasSignature) {
      _message('Ask the customer to sign inside the signature box.');
      return;
    }
    if (widget.requirements.requireGps &&
        (latitude == null || longitude == null)) {
      _message('Capture the delivery GPS location before continuing.');
      return;
    }
    final quantities = <Map<String, dynamic>>[];
    if (deliveryResult == 'Partially Delivered') {
      if (orderItems.isEmpty) {
        _message('Refresh the route to load the Sales Order item quantities.');
        return;
      }
      for (final item in orderItems) {
        final value = double.tryParse(
          deliveredQty['${item.salesOrder}:${item.itemCode}']?.text ?? '',
        );
        if (value == null || value < 0 || value > item.qty) {
          _message(
            'Enter a delivered quantity from 0 to ${item.qty} for ${item.itemCode}.',
          );
          return;
        }
        quantities.add(<String, dynamic>{
          'sales_order': item.salesOrder,
          'item_code': item.itemCode,
          'qty': value,
        });
      }
    }
    final collected =
        collectionAmount.text.trim().isEmpty
            ? 0.0
            : double.tryParse(collectionAmount.text.trim());
    if (collected == null || collected < 0) {
      _message('Enter a valid non-negative collection amount.');
      return;
    }
    setState(() => submitting = true);
    try {
      final signatureValue =
          deliveryResult == 'Failed' || !signature.hasSignature
              ? ''
              : 'data:image/png;base64,${base64Encode(await (widget.signatureEncoder?.call(signatureBoundary) ?? _capturePng()))}';
      await widget.onSubmit(
        ProofOfDeliverySubmission(
          eventId: widget.eventId,
          routeName: widget.route.name,
          stopName: widget.stop.name,
          recipientName: recipientName,
          signatureBase64: signatureValue,
          notes: notes.text.trim(),
          deliveryResult: deliveryResult,
          deliveredQuantities: quantities,
          failureReason: failureReason.text.trim(),
          photoBase64: photoBase64,
          latitude: latitude,
          longitude: longitude,
          collectionAmount: collected,
          collectionMode: collected > 0 ? collectionMode : '',
          collectionReference: collectionReference.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted) _message('$exception');
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  Future<void> _choosePhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder:
          (context) => SafeArea(
            child: Wrap(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take photo'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from device'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ],
            ),
          ),
    );
    if (source == null) return;
    try {
      final image = await imagePicker.pickImage(
        source: source,
        imageQuality: 72,
        maxWidth: 1600,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      final isPng =
          bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4e &&
          bytes[3] == 0x47;
      final isJpeg =
          bytes.length >= 3 &&
          bytes[0] == 0xff &&
          bytes[1] == 0xd8 &&
          bytes[2] == 0xff;
      if (!isPng && !isJpeg) {
        throw StateError('Choose a PNG or JPEG image.');
      }
      if (mounted) {
        setState(() {
          photoBase64 =
              'data:image/${isPng ? 'png' : 'jpeg'};base64,${base64Encode(bytes)}';
        });
      }
    } catch (exception) {
      if (mounted) _message('$exception');
    }
  }

  Future<void> _captureLocation() async {
    setState(() => collectingLocation = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Enable location services before capturing GPS.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Location permission was not granted.');
      }
      final position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          latitude = position.latitude;
          longitude = position.longitude;
        });
      }
    } catch (exception) {
      if (mounted) _message('$exception');
    } finally {
      if (mounted) setState(() => collectingLocation = false);
    }
  }

  Future<Uint8List> _capturePng() async {
    final boundary = signatureBoundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      throw StateError('The signature image is not ready.');
    }
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) {
      throw StateError('The signature image could not be created.');
    }
    return data.buffer.asUint8List();
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}

class SignatureController extends ChangeNotifier {
  final List<List<Offset>> _strokes = <List<Offset>>[];

  List<List<Offset>> get strokes => _strokes;
  bool get hasSignature =>
      _strokes.fold<int>(0, (sum, stroke) => sum + stroke.length) >= 3;

  void start(Offset point) {
    _strokes.add(<Offset>[point]);
    notifyListeners();
  }

  void append(Offset point) {
    if (_strokes.isEmpty) start(point);
    _strokes.last.add(point);
    notifyListeners();
  }

  void clear() {
    _strokes.clear();
    notifyListeners();
  }
}

class SignaturePad extends StatelessWidget {
  const SignaturePad({super.key, required this.controller});

  final SignatureController controller;

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: <Type, GestureRecognizerFactory>{
        EagerGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown:
            (PointerDownEvent event) => controller.start(event.localPosition),
        onPointerMove:
            (PointerMoveEvent event) => controller.append(event.localPosition),
        child: AnimatedBuilder(
          animation: controller,
          builder:
              (_, _) => CustomPaint(
                painter: _SignaturePainter(controller.strokes),
                child: const SizedBox.expand(),
              ),
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = OpsColors.ink
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 3.2
          ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final point in stroke.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SignaturePainter oldDelegate) => true;
}

class _RouteError extends StatelessWidget {
  const _RouteError({required this.message, required this.onRetry});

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
            const Icon(Icons.cloud_off_outlined, size: 52),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
