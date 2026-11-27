# CassarCamilleri Logistics

Responsive Flutter client for CassarCamilleri warehouse picking and transport execution.

Repository: [neuradix-logistics-app](https://github.com/KevinBusuttil/neuradix-logistics-app).
Start with [REPO_CONTEXT.md](REPO_CONTEXT.md) to locate implementation and tests.

This is a separate Android/iOS/desktop application, but it uses the same Frappe site as Neuradix
POS and the CC Connect customer portal. The site contains all Cassar backend apps; this project does
not create or depend on a second operations bench.

## Implemented Workflow

- Login against the dedicated Neuradix Cassar bench.
- Role-driven planner, picker, checker, loader, and driver navigation.
- Insight Transport Plan create, preview, apply, route, and Pick List handoff through the Cassar operations facade.
- ERPNext Pick List claim, barcode/item scanning, completion, independent checking, rejection, and approval.
- Route manifest preparation, load scanning, completeness checks, and dispatch.
- Full, partial, and failed delivery with signature, recipient, optional photo/GPS, collection details, and reconciliation status.
- SQLite session/cache plus stable idempotent event IDs and bounded offline scan replay.
- Phone drawer, tablet compact rail, and desktop extended rail from one codebase.

The frontend calls `neuradix_cassar_ops.api.v1.*` and the reusable Neuradix login endpoint. It has
no external-system integration. Insight and ERPNext remain behind the backend facade.

## Run

```bash
cd neuradix-logistics-app
flutter run -d Medium_Tablet \
  --dart-define=OPS_BACKEND_URL=http://10.0.2.2:8008
```

Run formatting checks, analysis, and all frontend tests with `./run_tests.sh`.
The script works from any current directory and requires Dart and Flutter on `PATH`.
For the existing shared bench layout, run the complete backend and frontend solution with
`../neuradix-bench/run_all_tests.sh`.

The manual POS-to-delivery scenario is documented in the
[backend UAT guide](https://github.com/KevinBusuttil/neuradix-logistics-frappe-app/blob/main/docs/POS_TO_DELIVERY_UAT.md).
