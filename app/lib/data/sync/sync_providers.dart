import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'sync_client.dart';
import 'sync_engine.dart';

final syncClientProvider = Provider<SyncClient>((ref) => SyncClient());

final syncEngineProvider = Provider<SyncEngine>((ref) => SyncEngine(
      ref.read(storeProvider),
      ref.read(syncClientProvider),
    ));
