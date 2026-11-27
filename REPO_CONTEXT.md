# CassarCamilleri Logistics Flutter Context

This repository is the responsive, offline-capable CassarCamilleri warehouse and delivery execution client.

Repository: [neuradix-logistics-app](https://github.com/KevinBusuttil/neuradix-logistics-app).
Paths below are relative to this repository unless identified as shared-bench paths.
Search this map first; if a needed file is missing, locate it and update the map.

## Backend Boundary
- This is a standalone Flutter application but not a standalone backend deployment.
- It shares the Frappe site with Neuradix POS and CC Connect; the existing shared-bench path is `../neuradix-bench/sites/neuradix-cassar.localhost`.
- In production it must use the same Cassar ERP hostname as those clients, for example `https://erp.cassarcamilleri.com`.
- Its dedicated API namespace is `neuradix_cassar_ops.api.v1.*`; that backend facade delegates supported planning and picking behavior to Insight.

## First Places To Look
- Application and theme: `lib/src/app`
- User-facing branding constants: `lib/src/app/ops_branding.dart`
- Backend API client: `lib/src/data/ops_api_client.dart`
- SQLite schema/cache/event queue: `lib/src/data/ops_database.dart`
- API models: `lib/src/domain/models.dart`
- Responsive screens: `lib/src/ui`
- Route detail and signature capture: `lib/src/ui/route_delivery_screen.dart`
- Planner, picking, checking, and loading screens: `lib/src/ui/operations_shell.dart`
- End-to-end UAT guide: [backend docs/POS_TO_DELIVERY_UAT.md](https://github.com/KevinBusuttil/neuradix-logistics-frappe-app/blob/main/docs/POS_TO_DELIVERY_UAT.md)
- Unit/widget tests: `test`
- Test-runner portability and failure handling: `test/test_runner_test.dart`
- Repository trigger: `run_tests.sh`
- Whole-solution trigger in the existing shared-bench layout: `../neuradix-bench/run_all_tests.sh`
- Generated distributables: `dist/` (ignored; publish binaries separately from source)

## Runtime Boundary
- Flutter calls only `neuradix_cassar_ops.api.v1.*`, except reusable Neuradix login for API-token issuance.
- The backend facade communicates with Insight and ERPNext. This frontend never imports or calls Insight or AX directly.
- Phone uses a navigation drawer, tablet uses a compact rail, and desktop uses an extended rail.
- SQLite stores the session, Pick List queues, route cache, and stable idempotent offline events.
- Android emulator default backend is `http://10.0.2.2:8008`; override with `--dart-define=OPS_BACKEND_URL=...`.

## Implemented Slice
- Backend login and role-driven bootstrap.
- Insight Transport Plan listing/creation, route preview/apply, and ERPNext Pick List handoff.
- Available/mine/checking Pick List queues with claim, barcode/item scan, completion, checker claim, approve, and reject/rework.
- Route manifest preparation, load scan, completeness validation, and dispatch.
- Route-stop detail with linked Sales Orders, full/partial/failed outcomes, recipient, touch/stylus/mouse signature, optional photo/GPS, collections, and delivery reconciliation results.
- Stable idempotent workflow/POD event IDs and bounded offline scan replay; retryable network failures are distinguished from server validation failures.
- Platform scaffolds for Android, iOS, macOS, Windows, Linux, and web; SQLite runtime support currently targets Android, iOS, macOS, Windows, and Linux.
