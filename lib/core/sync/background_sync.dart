import 'package:workmanager/workmanager.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import '../database/database_provider.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import 'sync_service.dart';

const backgroundSyncTask = "backgroundSyncTask";

/// 🔥 REQUIRED for background isolate
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == backgroundSyncTask) {
      try {
        // 🔥 Reinitialize Firebase in background isolate
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );

        // 🗄 Recreate database & repository
        final db = DatabaseProvider().database;
        final repository = ChatRepositoryImpl(db);
        final syncService = SyncService(repository);

        // 🔄 Run immediate sync
        await syncService.syncNow();

        return true;
      } catch (e) {
        return false;
      }
    }

    return false;
  });
}