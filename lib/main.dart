import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app/fixly_app.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/local_store.dart';
import 'services/location_service.dart';
import 'services/report_service.dart';

/// Real entry point: initializes Firebase (team project fixly-691c0,
/// Spark plan — Auth + Firestore only, no Storage) and the on-device
/// offline queue, then injects the real services. Tests pump
/// [FixlyApp] or individual screens directly with fakes/no services,
/// so they never initialize or call Firebase.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await LocalStore.instance.initialize();
  runApp(
    FixlyApp(
      authService: FirebaseAuthService(),
      reportService: FirebaseReportService(),
      locationService: const GeolocatorLocationService(),
      localStore: LocalStore.instance,
    ),
  );
}
