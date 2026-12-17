# Firebase integration

Fixly runs on the team's Firebase project **fixly-691c0**, on the free
**Spark** plan only — never upgrade to Blaze. Only Firebase Authentication
(email/password) and Cloud Firestore are used; no Cloud Storage and no
Cloud Functions.

The full guide — data model (`users/{uid}`, `reports/{id}`), roles,
creating staff accounts in the admin web panel, first-admin bootstrap in
the Firebase console, deploying the security rules, console-access
checks, and local emulators — is in
[`firebase/README.md`](firebase/README.md). That file is the single source
of truth; this page is just a pointer so the two never contradict.

Quick map:

| Piece | Where |
| --- | --- |
| Firestore security rules + indexes | `firebase/firestore.rules`, `firebase/firestore.indexes.json` |
| Rules/indexes paths + emulator ports (Auth 9099, Firestore 8080, UI on) | `firebase.json` (repo root) |
| Default Firebase project (`fixly-691c0`) | `.firebaserc` (repo root) |
| Web dashboard config (public by design) | `web-admin/src/firebase.ts` |
| Mobile app config (FlutterFire-generated) | `lib/firebase_options.dart` |

Rules are not live until someone with console/CLI access to fixly-691c0
publishes them (`firebase deploy --only firestore:rules`, or paste into
Firestore Database → Rules in the console). The Email/Password sign-in
provider must also be enabled in the console. See the checklist at the
top of `firebase/README.md`.
