# Integrating this UI with the existing Fixly backend

The separate Codex repository described in the prior audit already contains `connected_app.dart`, `cloud_runtime.dart`, SQLite outbox code, backend Cloud Functions, Firestore rules and dashcam inference scaffolding.

**Do not replace them with the local demo store.** Instead:

1. Keep the existing Firebase initialization and sign-in implementation, and use the new splash/auth UI to call the existing authentication service.
2. Read user role and department from trusted Firestore account profiles; do not trust any client-supplied employee/admin role.
3. Reuse the existing SQLite evidence outbox, GPS timestamps, retry receipts and upload transport instead of `LocalStore.addReport` for authenticated citizen observations.
4. Replace the `CameraPage` review category placeholder with output from the actual deployed YOLO/LiteRT detector, but don't assume a class is detected unless inference succeeds.
5. Connect Gallery and Live Camera captures to that same model adapter.
6. Add autonomous camera frame sampling/tracking, evidence gathering, deduplication and offline queue as a **separate verified milestone**; never require driver interaction after session start.
7. Use authenticated, department-scoped employee assignments and server-enforced required evidence and resolution review.
8. Test on Redmi Note 13 Pro 4G (Helio G99-Ultra), then benchmark on iQOO Neo 10 as the primary AI-performance target.

Only after end-to-end device tests should the application advertise automatic AI reporting or cloud synchronization as active.
