import 'package:flutter/material.dart';

import 'app/fixly_app.dart';
import 'services/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStore.instance.initialize();
  runApp(const FixlyApp());
}
