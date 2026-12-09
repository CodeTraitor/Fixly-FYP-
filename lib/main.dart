import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app/fixly_app.dart';
import 'firebase_options.dart';
import 'services/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization note: $e');
  }
  await LocalStore.instance.initialize();
  runApp(const FixlyApp());
}
