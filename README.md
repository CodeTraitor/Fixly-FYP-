# Fixly — Flutter Android Mobile Application (First Functional Milestone)

This repository contains a **real Flutter/Dart Android mobile application source project** for the initial Fixly milestone: **splash screen, citizen/field employee sign-in and sign-up, role-based dashboards, camera permission on entering the citizen dashboard, live native camera preview, photo capture, gallery upload, local evidence/Reports, and employee resolution proof**.

It is **NOT** the completed AI/Firebase autonomous reporting product. This version deliberately does not fabricate AI predictions, cloud syncing, or secure employee authorization.

## Included screens

- Branded Fixly splash and onboarding screen.
- Sign-in screen (citizen and employee accounts automatically open their own dashboards).
- Sign-up screen (choose citizen or field employee; the employee role is permitted locally **for demo purposes only**).
- Citizen Home: **“Make your city better” appears exactly once**, with Live Camera and Upload Picture as the two prominent capture choices.
- Camera permission request upon citizen dashboard entry, with denied-permission guidance.
- Live Android camera view and functional Capture button.
- Gallery image picker.
- Capture review: description optional; AI category explicitly marked unavailable pending actual model integration.
- Reports tab: locally retained evidence, approximate GPS if permission was granted, and reporting status.
- Employee dashboard: demo task list, task details, progress updates, and mandatory image proof to resolve.
- Account page and sign-out for both roles.

## Platform/SDK prerequisite

The environment used to author this repository did **not** have Flutter/Dart SDK installed, so the Android Gradle wrapper and other standard files must be generated on a development machine with Flutter installed. **The Dart code has not been compiled or run in an Android emulator/phone in this environment.** The project includes an AndroidManifest.xml with camera and location permissions.

Prerequisites:
- Flutter stable SDK with Dart 3.4 or later.
- Android Studio with Android SDK and a configured emulator **or physical Android device**.
- Android minSdk appropriate for the `camera`, `geolocator` and `permission_handler` packages (adjust if `flutter create` defaults conflict; Android API 23+ recommended).

### Windows (PowerShell)

```powershell
cd fixly_flutter_android
flutter doctor
.\scripts\setup-windows.ps1
flutter devices
flutter run
```

Or run these individually:

```powershell
flutter create --platforms=android --org com.fixly .
flutter pub get
flutter analyze
flutter test
flutter run
```

### macOS/Linux

```bash
cd fixly_flutter_android
./scripts/setup-macos-linux.sh
flutter run
```

The `flutter create` command generates the standard Android Gradle files and other required platform boilerplate while keeping existing source files. If it asks about overwriting existing project files, preserve `lib/`, `pubspec.yaml`, and `android/app/src/main/AndroidManifest.xml` from this repository.

## Testing the full local demo

1. Launch the app and tap **Get started**.
2. Sign up as **Citizen** using an email and password of at least 8 characters.
3. On entering the citizen dashboard, Android should request **camera access**. Allow or deny; you can still use gallery upload if denied.
4. Select **Live camera** to view the real camera and capture a photo, or **Upload picture** to choose a gallery photo.
5. On Review Capture, optionally enter a description and tap **Save evidence on device**. Location permission is requested at save time, only if location services are enabled.
6. The saved evidence appears under **Reports**, not on Citizen Home.
7. Sign out, create an **Employee** demo account, and open the employee dashboard.
8. Open an available demo report, change progress, upload a repair photograph, and select **Resolve with proof**. It prevents resolution without evidence.

### What works versus what is not connected

| Feature | State |
|---|---|
| Splash / auth screen / navigation | Implemented in Flutter source |
| Citizen and employee demo account creation | Local-only (not production authentication) |
| Camera permission and native preview | Implemented in source; requires real device verification |
| Camera photo capture and gallery selection | Implemented in source; requires device verification |
| Local evidence and Reports | Local-only |
| GPS on save | Best-effort with user permission; approximate phone location |
| Employee proof requirement | Enforced by the local demo UI and storage logic |
| TensorFlow Lite / YOLO AI inference | **Not implemented** |
| Auto dashcam detection, no-interaction report submission | **Not implemented** |
| Firebase Auth / Firestore / Cloud Storage / automatic offline sync | **Not implemented in this standalone app** |
| Real department assignment and verified employee identity | **Not implemented** |

## Important security architecture

The local account store is **not secure production authentication**. Its locally salted SHA-256 hash is only for offline interface testing, and local employee registration has no approval gate. Do not deploy this mode or treat it as server authorization. When integrating the existing Fixly Firebase backend, employee roles must be assigned/approved by administrators on the server, and citizen registration must not allow creating a privileged employee role directly.

**Likewise, the employee task list currently displays reports stored locally on the same device only so its UI can be exercised.** Real employee tasks require backend filtering and role/department enforcement.

## Integration into your existing Codex Fixly repository

Your audited codebase already has substantial Flutter, Firebase, offline SQLite outbox and AI files. This is a **standalone first-screen milestone**, not a replacement for that existing codebase. **Do not overwrite** the existing `apps/mobile` directory with it. Merge the UI screens and theme into the existing app through reviewed changes, reusing the existing trusted Firebase authentication and SQLite/AI components rather than duplicating them.

See [FIREBASE_INTEGRATION.md](FIREBASE_INTEGRATION.md) for the recommended merge contract.
