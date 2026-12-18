import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/store_factory.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final overrides = await openStore();
  runApp(ProviderScope(overrides: overrides, child: const PharmacyApp()));
}
